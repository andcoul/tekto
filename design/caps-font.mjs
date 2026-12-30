// Makes the font for titles and buttons: Archivo Italic where every small letter draws its capital.
// The app keeps normal text ("Start workout"), so screen readers and tests see words, and the
// screen shows START WORKOUT. Archivo is SIL OFL 1.1 with no reserved font name.
//   node design/caps-font.mjs <Archivo-Italic.ttf> <out.ttf>
import fs from 'node:fs';

const checksum = (b) => {
  let sum = 0;
  for (let i = 0; i < b.length; i += 4) {
    sum = (sum + (((b[i] || 0) << 24) | ((b[i + 1] || 0) << 16) | ((b[i + 2] || 0) << 8) | (b[i + 3] || 0))) >>> 0;
  }
  return sum >>> 0;
};

function readCmap(cmap) {
  const map = new Map();
  for (let i = 0; i < cmap.readUInt16BE(2); i++) {
    const t = cmap.subarray(cmap.readUInt32BE(4 + i * 8 + 4));
    const format = t.readUInt16BE(0);
    if (format === 12) {
      for (let g = 0; g < t.readUInt32BE(12); g++) {
        const o = 16 + g * 12, start = t.readUInt32BE(o), end = t.readUInt32BE(o + 4), gid = t.readUInt32BE(o + 8);
        for (let c = start; c <= end; c++) map.set(c, gid + c - start);
      }
    } else if (format === 4) {
      const n = t.readUInt16BE(6) / 2;
      for (let s = 0; s < n; s++) {
        const end = t.readUInt16BE(14 + s * 2), start = t.readUInt16BE(16 + n * 2 + s * 2);
        const delta = t.readUInt16BE(16 + n * 4 + s * 2), ro = 16 + n * 6 + s * 2, range = t.readUInt16BE(ro);
        for (let c = start; c <= end && c !== 0xffff; c++) {
          let g = range === 0 ? c : t.readUInt16BE(ro + range + (c - start) * 2);
          if (range === 0 || g !== 0) g = (g + delta) & 0xffff;
          if (g) map.set(c, g);
        }
      }
    }
  }
  return map;
}

/** One format 12 table, used for both the Unicode and the Windows platform. */
function writeCmap(map) {
  const groups = [];
  for (const [c, g] of [...map].sort((a, b) => a[0] - b[0])) {
    const last = groups.at(-1);
    if (last && c === last.end + 1 && g === last.gid + c - last.start) last.end = c;
    else groups.push({ start: c, end: c, gid: g });
  }
  const out = Buffer.alloc(20 + 16 + groups.length * 12);
  out.writeUInt16BE(2, 2);
  for (const [i, [platform, encoding]] of [[0, 4], [3, 10]].entries()) {
    out.writeUInt16BE(platform, 4 + i * 8);
    out.writeUInt16BE(encoding, 6 + i * 8);
    out.writeUInt32BE(20, 8 + i * 8);
  }
  out.writeUInt16BE(12, 20);
  out.writeUInt32BE(16 + groups.length * 12, 24);
  out.writeUInt32BE(groups.length, 32);
  groups.forEach((g, i) => [g.start, g.end, g.gid].forEach((v, k) => out.writeUInt32BE(v, 36 + i * 12 + k * 4)));
  return out;
}

function capsFont(font) {
  const tables = [];
  for (let i = 0; i < font.readUInt16BE(4); i++) {
    const o = 12 + i * 16, at = font.readUInt32BE(o + 8), length = font.readUInt32BE(o + 12);
    tables.push({ tag: font.toString('latin1', o, o + 4), data: Buffer.from(font.subarray(at, at + length)) });
  }
  const cmap = tables.find((t) => t.tag === 'cmap');
  const map = readCmap(cmap.data);
  for (const c of [...map.keys()]) {
    const upper = String.fromCodePoint(c).toUpperCase();
    const u = upper.codePointAt(0);
    if (u !== c && [...upper].length === 1 && map.has(u)) map.set(c, map.get(u));
  }
  cmap.data = writeCmap(map);
  tables.find((t) => t.tag === 'head').data.writeUInt32BE(0, 8);

  const header = Buffer.alloc(12 + tables.length * 16);
  font.copy(header, 0, 0, 12);
  let at = header.length;
  const parts = [header];
  tables.forEach((t, i) => {
    const o = 12 + i * 16, padded = Buffer.alloc(Math.ceil(t.data.length / 4) * 4);
    t.data.copy(padded);
    header.write(t.tag, o, 'latin1');
    header.writeUInt32BE(checksum(t.data), o + 4);
    header.writeUInt32BE(at, o + 8);
    header.writeUInt32BE(t.data.length, o + 12);
    if (t.tag === 'head') t.at = at;
    parts.push(padded);
    at += padded.length;
  });
  const out = Buffer.concat(parts);
  out.writeUInt32BE((0xb1b0afba - checksum(out)) >>> 0, tables.find((t) => t.tag === 'head').at + 8);
  return out;
}

const [, , input, output] = process.argv;
fs.writeFileSync(output, capsFont(fs.readFileSync(input)));
