// The photos in the app must show the clips in use (reported 2026-12-29: clips were replaced, their
// photos were not).
import assert from 'node:assert/strict';
import { existsSync, readFileSync } from 'node:fs';
import { test } from 'node:test';
import { clipOf, photoOf, settingsFile, stamp } from './app-photos.js';

const settings = JSON.parse(readFileSync(settingsFile, 'utf8'));
const slugs = JSON.parse(readFileSync(new URL('../exercises/exercises.json', import.meta.url), 'utf8')).map((e) => e.slug);

test('every exercise has its photo in the app', () => {
  assert.deepEqual(slugs.filter((s) => !settings[s] || !existsSync(photoOf(s))), []);
});

test('no photo is older than its clip (run: node content/videos/app-photos.js)', () => {
  // Clips are not in git, so this checks only the ones on this computer.
  assert.deepEqual(slugs.filter((s) => existsSync(clipOf(s)) && settings[s]?.from !== stamp(clipOf(s), settings[s])), []);
});
