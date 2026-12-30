// Draws the app icon for iOS and Android, and the files in design/brand, from the Tekto symbol: a
// loaded bar whose two inner plates are yellow (design of 2026-12-30, "Components" page).
//   node design/app-icon.mjs
import fs from 'node:fs';
import path from 'node:path';
import zlib from 'node:zlib';

const root = path.resolve(import.meta.dirname, '..');
const rack = [27, 33, 39], chalk = [244, 244, 240], carbon = [16, 20, 24], bumper = [255, 210, 31];

/** The symbol on its 34 × 24 grid: [x, y, width, height]. */
const bar = [[0, 10.5, 34, 3], [5, 5, 4, 14], [25, 5, 4, 14]], plates = [[10, 0, 5, 24], [19, 0, 5, 24]];

function png(size, { background, line = chalk, plate = bumper, scale, corner = 0 }) {
  const channels = background && !corner ? 3 : 4, px = Buffer.alloc(size * size * channels);
  const k = scale * size, left = (size - 34 * k) / 2, top = (size - 24 * k) / 2;
  const shapes = [...bar.map((r) => [r, line]), ...plates.map((r) => [r, plate])]
    .map(([[x, y, w, h], color]) => [left + x * k, top + y * k, left + (x + w) * k, top + (y + h) * k, color]);
  const cover = (a0, a1, b) => Math.max(0, Math.min(a1, b + 1) - Math.max(a0, b));
  const r = corner * size;
  for (let y = 0; y < size; y++) {
    for (let x = 0; x < size; x++) {
      // Colours times how much of the pixel they fill, then divided back.
      let sum = background ? [...background] : [0, 0, 0], alpha = background ? 1 : 0;
      for (const [x0, y0, x1, y1, color] of shapes) {
        const a = cover(x0, x1, x) * cover(y0, y1, y);
        if (!a) continue;
        sum = sum.map((v, i) => v * (1 - a) + color[i] * a);
        alpha = alpha * (1 - a) + a;
      }
      const o = (y * size + x) * channels;
      for (let i = 0; i < 3; i++) px[o + i] = Math.round(alpha ? sum[i] / alpha : 0);
      if (channels === 4) {
        const dx = Math.max(r - x - .5, x + .5 - (size - r), 0), dy = Math.max(r - y - .5, y + .5 - (size - r), 0);
        const edge = r ? Math.min(1, Math.max(0, r - Math.hypot(dx, dy) + .5)) : 1;
        px[o + 3] = Math.round(alpha * edge * 255);
      }
    }
  }
  const chunk = (type, data) => {
    const body = Buffer.concat([Buffer.from(type), data]), out = Buffer.alloc(body.length + 8);
    out.writeUInt32BE(data.length, 0);
    body.copy(out, 4);
    out.writeUInt32BE(zlib.crc32(body), body.length + 4);
    return out;
  };
  const head = Buffer.alloc(13);
  head.writeUInt32BE(size, 0);
  head.writeUInt32BE(size, 4);
  head.set([8, channels === 3 ? 2 : 6, 0, 0, 0], 8);
  const rows = Buffer.concat(Array.from({ length: size }, (_, y) =>
    Buffer.concat([Buffer.from([0]), px.subarray(y * size * channels, (y + 1) * size * channels)])));
  return Buffer.concat([Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]), chunk('IHDR', head),
    chunk('IDAT', zlib.deflateSync(rows, { level: 9 })), chunk('IEND', Buffer.alloc(0))]);
}

const save = (file, data) => fs.writeFileSync(path.join(root, file), data);
// The symbol is 76 of the icon's 112 units wide.
const dark = { background: rack, scale: 2.24 / 112 };

const ios = 'mobile/ios/Runner/Assets.xcassets/AppIcon.appiconset';
for (const { filename, size, scale } of JSON.parse(fs.readFileSync(path.join(root, ios, 'Contents.json'))).images) {
  if (filename) save(`${ios}/${filename}`, png(Math.round(parseFloat(size) * parseFloat(scale)), dark));
}

const res = 'mobile/android/app/src/main/res';
for (const [density, k] of Object.entries({ mdpi: 1, hdpi: 1.5, xhdpi: 2, xxhdpi: 3, xxxhdpi: 4 })) {
  save(`${res}/mipmap-${density}/ic_launcher.png`, png(48 * k, { ...dark, corner: 26 / 112 }));
  // Phones cut the adaptive icon from the middle 72 of its 108 units.
  save(`${res}/mipmap-${density}/ic_launcher_foreground.png`, png(108 * k, { scale: 2.24 / 112 * 72 / 108 }));
}

save('design/brand/app-icon-1024.png', png(1024, dark));
save('design/brand/app-icon-light-1024.png', png(1024, { ...dark, background: chalk, line: carbon, plate: carbon }));
save('design/brand/mark-1024.png', png(1024, { scale: 1 / 36 }));
save('design/brand/tekto-mark.svg', `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 34 24">
  <path d="M0 10.5h34v3H0zM5 5h4v14H5zM25 5h4v14h-4z" fill="#F4F4F0"/>
  <path d="M10 0h5v24h-5zM19 0h5v24h-5z" fill="#FFD21F"/>
</svg>
`);
