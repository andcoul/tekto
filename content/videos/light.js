// One light for the whole library. The clips were made with different lights, from a nearly black gym
// to a pale concrete wall, and next to each other they must look like one set. Each clip gets one
// correction for its whole length, so it cannot flicker and the loop stays clean:
//   - a dark clip gets its shadows lifted, and black stays black;
//   - a bright room is toned down, and skin and highlights stay bright;
//   - the colour of the room moves part of the way to the shared cool tone.
import { execFile } from 'node:child_process';
import { promisify } from 'node:util';

const run = promisify(execFile);

export const LIGHT = {
  mean: 30, // average brightness every clip moves towards (0–255)
  cast: -0.45, // (red − blue) / brightness of the room
  dimMin: 0.62, liftMax: 1.45, // limits, so no clip looks processed
};

const clamp = (v, lo, hi) => Math.min(hi, Math.max(lo, v));
const luma = (p, i) => 0.2126 * p[i] + 0.7152 * p[i + 1] + 0.0722 * p[i + 2];
/**
 * The correction for one clip.
 * @param {Uint8Array} rgb pixels sampled over the whole clip (r, g, b, r, g, b, …)
 * @returns {{mean:number, dim:number, lift:number, shift:number, filter:string}}
 */
export function lightFor(rgb) {
  const count = Math.floor(rgb.length / 3);
  const y = new Float64Array(count);
  let sum = 0;
  for (let i = 0; i < count; i++) sum += y[i] = luma(rgb, i * 3);
  const mean = sum / count;

  // Colour of the room: the darkest three quarters, which leaves out skin and lamps.
  const limit = Float64Array.from(y).sort()[Math.floor(count * 0.75)];
  let red = 0, green = 0, blue = 0;
  for (let i = 0; i < count; i++) if (y[i] <= limit) [red, green, blue] = [red + rgb[i * 3], green + rgb[i * 3 + 1], blue + rgb[i * 3 + 2]];
  const cast = (red - blue) / Math.max(1, (red + green + blue) / 3);
  const shift = clamp(0.2 * (LIGHT.cast - cast), -0.06, 0.05);

  let dim = 1, lift = 1;
  if (mean > LIGHT.mean) {
    dim = Math.max(LIGHT.dimMin, Math.sqrt(LIGHT.mean / mean));
  } else {
    let hi = LIGHT.liftMax;
    for (let n = 0; n < 20; n++) {
      const g = (lift + hi) / 2;
      let s = 0;
      for (let i = 0; i < count; i++) s += (y[i] / 255) ** (1 / g);
      if ((s / count) * 255 > LIGHT.mean) hi = g; else lift = g;
    }
  }
  return { mean, dim, lift, shift, filter: filterFor({ dim, lift, shift }) };
}

/** Brightness after the correction, for brightness x (both 0–1). */
export function toneAt(x, { dim, lift }) {
  if (dim < 1) return x * (dim + (1 - dim) * x ** 1.6);
  // A straight line below 4 %, so black stays black and noise is not lifted.
  return x > 0.04 ? x ** (1 / lift) : (x * 0.04 ** (1 / lift)) / 0.04;
}

/**
 * The ffmpeg filter. Only brightness gets the curve: a curve on red, green and blue apart breaks dark
 * walls into green and purple bands. All of it in 10 bits, with a light smoothing of flat walls.
 */
export function filterFor({ dim, lift, shift }) {
  const n = (v) => v.toFixed(4);
  const x = `clip((val-64)/876,0,1)`;
  const tone = dim < 1
    ? `${x}*(${n(dim)}+${n(1 - dim)}*pow(${x},1.6))`
    : `if(gt(${x},0.04),pow(${x},${n(1 / lift)}),${x}*${n(0.04 ** (1 / lift) / 0.04)})`;
  const color = dim < 1 ? (1 + dim) / 2 : 1 + 0.5 * (lift - 1);
  const chroma = `clip((val-512)*${n(color)}+512,64,960)`;
  return `format=gbrp10le,colorchannelmixer=rr=${n(1 + shift)}:bb=${n(1 - shift)},format=yuv420p10le,` +
    `lutyuv=y='64+876*(${tone})':u='${chroma}':v='${chroma}',deband=1thr=0.008:2thr=0.008:3thr=0.008:range=16:blur=1`;
}

/** Samples a clip about three times in two seconds, small, and works out its correction. */
export async function measureLight(file) {
  const { stdout } = await run('ffmpeg', ['-v', 'error', '-threads', '1', '-i', file, '-vf',
    'fps=1.5,scale=90:160:force_original_aspect_ratio=increase,crop=90:160,format=rgb24', '-f', 'rawvideo', '-'],
  { encoding: 'buffer', maxBuffer: 64 * 1024 * 1024 });
  return lightFor(stdout);
}
