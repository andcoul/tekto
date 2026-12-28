// T141 — run with `node --test`.
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { applyReviews } from './record-review.js';

const lib = () => [{ slug: 'a' }, { slug: 'b', video_review: { source: 'generated', status: 'passed', reviewed_by: 'product owner', reviewed_on: '2026-11-20' } }, { slug: 'c' }];

test('records the folder status for each reviewed slug and leaves unreviewed ones alone', () => {
  const { exercises, changed } = applyReviews(lib(), new Map([['a', 'needs_fix'], ['b', 'passed']]), { on: '2026-11-23', by: 'product owner' });
  assert.deepEqual(exercises[0].video_review, { source: 'generated', status: 'needs_fix', reviewed_by: 'product owner', reviewed_on: '2026-11-23', attempts: 1 });
  assert.equal(exercises[1].video_review.reviewed_on, '2026-11-20', 'an unchanged status keeps its date');
  assert.equal(exercises[2].video_review, undefined);
  assert.deepEqual(changed, ['a']);
});

test('a status change updates the date', () => {
  const { exercises, changed } = applyReviews(lib(), new Map([['b', 'needs_fix']]), { on: '2026-11-23', by: 'product owner' });
  assert.equal(exercises[1].video_review.status, 'needs_fix');
  assert.equal(exercises[1].video_review.reviewed_on, '2026-11-23');
  assert.deepEqual(changed, ['b']);
});

// T211 (FR-014, Clarification 2026-12-06): one attempt per generated clip reviewed, counted by the clip's hash.
const on = { on: '2026-12-17', by: 'product owner' };
const fixed = (attempts, sha) => [{ slug: 'a', video_review: { source: 'generated', status: 'needs_fix', reviewed_by: 'product owner', reviewed_on: '2026-11-23', attempts, clip_sha: sha } }];

test('a first review is attempt 1 and stores the clip hash', () => {
  const { exercises } = applyReviews([{ slug: 'a' }], new Map([['a', { status: 'needs_fix', sha: 's1' }]]), on);
  assert.equal(exercises[0].video_review.attempts, 1);
  assert.equal(exercises[0].video_review.clip_sha, 's1');
});

test('a regenerated clip (new hash) that fails again is the next attempt, even with no status change', () => {
  const { exercises, changed } = applyReviews(fixed(1, 's1'), new Map([['a', { status: 'needs_fix', sha: 's2' }]]), on);
  assert.equal(exercises[0].video_review.attempts, 2);
  assert.equal(exercises[0].video_review.reviewed_on, '2026-12-17');
  assert.deepEqual(changed, ['a']);
});

test('a regenerated clip that passes is also counted', () => {
  const { exercises } = applyReviews(fixed(2, 's2'), new Map([['a', { status: 'passed', sha: 's3' }]]), on);
  assert.deepEqual([exercises[0].video_review.status, exercises[0].video_review.attempts], ['passed', 3]);
});

test('the same clip seen again is not a new attempt', () => {
  const { exercises, changed } = applyReviews(fixed(2, 's2'), new Map([['a', { status: 'needs_fix', sha: 's2' }]]), on);
  assert.equal(exercises[0].video_review.attempts, 2);
  assert.deepEqual(changed, []);
});

test('reviews recorded before T211 count as attempt 1; their first hash is not a new attempt', () => {
  const legacy = [{ slug: 'a', video_review: { source: 'generated', status: 'needs_fix', reviewed_by: 'product owner', reviewed_on: '2026-11-23' } }];
  const { exercises } = applyReviews(legacy, new Map([['a', { status: 'needs_fix', sha: 's1' }]]), on);
  assert.deepEqual([exercises[0].video_review.attempts, exercises[0].video_review.clip_sha, exercises[0].video_review.reviewed_on], [1, 's1', '2026-11-23']);
});
