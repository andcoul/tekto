// Exercise photos bundled in the app (mobile/assets/images/ex/<slug>.jpg), cut from the clips in
// out/<slug>/loop.mp4. app-photos.json says which moment and which part of the frame each photo shows,
// and which clip it was cut from, so app-photos.test.js fails when a clip changes and its photo does not.
//
//   node content/videos/app-photos.js             photos whose clip or settings changed
//   node content/videos/app-photos.js --all       every photo
//
// Per exercise: at = seconds into the clip; y = top of the 3:4 crop, in % of the frame height (0 to 25);
// top = where the person or the equipment starts, in % of the frame height.
import { execFile } from 'node:child_process';
import { createHash } from 'node:crypto';
import { existsSync, readFileSync, writeFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';
import { promisify } from 'node:util';

const here = dirname(fileURLToPath(import.meta.url));
const run = promisify(execFile);
export const settingsFile = join(here, 'app-photos.json');
export const clipOf = (slug) => join(here, 'out', slug, 'loop.mp4');
export const photoOf = (slug) => join(here, '../../mobile/assets/images/ex', `${slug}.jpg`);

/** The clip and the settings a photo was made from, as one short code. */
export const stamp = (clip, { at, y }) =>
  createHash('sha256').update(readFileSync(clip)).update(JSON.stringify([at, y, LOOK])).digest('hex').slice(0, 16);

// One exposure for the whole library: clips were made with different lights, and side by side on a
// shelf they must look like one set. Mean brightness goes to `mean`, within the gamma limits.
const LOOK = { mean: 50, min: 0.62, max: 1.5, curve: '0/0 0.13/0.07 0.5/0.53 1/1', width: 720, height: 960, quality: 4 };

async function brightness(clip, at, crop) {
  const { stdout } = await run('ffmpeg', ['-v', 'error', '-ss', String(at), '-i', clip, '-frames:v', '1',
    '-vf', `${crop},scale=1:1:flags=area,format=gray`, '-f', 'rawvideo', '-'], { encoding: 'buffer' });
  return stdout[0];
}

async function cut(slug, s) {
  const clip = clipOf(slug), crop = `crop=iw:iw*4/3:0:ih*${s.y / 100}`;
  const mean = Math.max(1, await brightness(clip, s.at, crop));
  // out = in^(1/gamma)
  const gamma = Math.min(LOOK.max, Math.max(LOOK.min, Math.log(mean / 255) / Math.log(LOOK.mean / 255)));
  await run('ffmpeg', ['-v', 'error', '-y', '-ss', String(s.at), '-i', clip, '-frames:v', '1', '-vf',
    `${crop},scale=${LOOK.width}:${LOOK.height}:flags=lanczos,eq=gamma=${gamma.toFixed(3)},curves=all='${LOOK.curve}',scale=out_range=full,format=yuvj420p`,
    '-q:v', String(LOOK.quality), '-map_metadata', '-1', photoOf(slug)]);
}

async function main(all) {
  const settings = JSON.parse(readFileSync(settingsFile, 'utf8'));
  const todo = Object.keys(settings).filter((slug) => existsSync(clipOf(slug)) &&
    (all || !existsSync(photoOf(slug)) || settings[slug].from !== stamp(clipOf(slug), settings[slug])));
  const queue = [...todo];
  await Promise.all(Array.from({ length: 5 }, async () => {
    for (let slug; (slug = queue.shift()); ) {
      await cut(slug, settings[slug]);
      settings[slug].from = stamp(clipOf(slug), settings[slug]);
    }
  }));
  const lines = Object.keys(settings).sort().map((k) => `  ${JSON.stringify(k)}: ${JSON.stringify(settings[k])}`);
  writeFileSync(settingsFile, `{\n${lines.join(',\n')}\n}\n`);
  console.log(`${todo.length} photo(s) made: ${todo.join(', ') || 'all were up to date'}`);
}

if (import.meta.url === pathToFileURL(process.argv[1] ?? '').href) await main(process.argv.includes('--all'));
