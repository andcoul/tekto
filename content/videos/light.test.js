import assert from 'node:assert/strict';
import test from 'node:test';
import { LIGHT, lightFor, toneAt } from './light.js';

const clip = (...colors) => Uint8Array.from(Array.from({ length: 400 }, (_, i) => colors[i % colors.length]).flat());
const tone = (l) => (x) => toneAt(x, l);

test('a dark clip is lifted, within the limit, and black and white stay', () => {
  const l = lightFor(clip([4, 6, 9], [14, 18, 24], [0, 0, 0]));
  assert.ok(l.lift > 1.2 && l.lift <= LIGHT.liftMax);
  assert.equal(l.dim, 1);
  const t = tone(l);
  assert.equal(t(0), 0);
  assert.equal(t(1), 1);
  assert.ok(t(0.2) > 0.2);
});

test('a bright room is toned down, highlights less than walls', () => {
  const l = lightFor(clip([120, 120, 118], [90, 92, 90]));
  assert.equal(l.dim, LIGHT.dimMin);
  assert.equal(l.lift, 1);
  const t = tone(l);
  assert.ok(t(0.62) / 0.62 > t(0.3) / 0.3);
  assert.equal(t(1), 1);
});

test('a clip that already has the shared light is left almost alone', () => {
  const l = lightFor(clip([24, 30, 37.5]));
  assert.ok(Math.abs(l.lift - 1) < 0.05 && l.dim > 0.95 && Math.abs(l.shift) < 0.01, JSON.stringify(l));
});

test('a brown room gets cooler and a very blue one warmer, only a little', () => {
  const brown = lightFor(clip([40, 32, 26])), blue = lightFor(clip([6, 14, 40]));
  assert.ok(brown.shift < 0 && brown.shift >= -0.06);
  assert.ok(blue.shift > 0 && blue.shift <= 0.05);
});
