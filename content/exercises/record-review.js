// T141: record the human form review from the review folders in design/videos.
//   node record-review.js [videosDir] [--by "product owner"] [--on YYYY-MM-DD]
// A clip in `Passed/` gets status "passed", a clip in `Need Fix/` gets "needs_fix"
// (folder → status in content/videos/checks.js). Clips outside those folders keep their review.
import { readdirSync, readFileSync, writeFileSync, existsSync } from 'node:fs';
import { createHash } from 'node:crypto';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { reviewStatusForFolder } from '../videos/checks.js';
import { exercisesToReplace } from './validate.js';

/**
 * Pure: returns a new list with `video_review` set from `reviewBySlug`, and the slugs that changed.
 * A review is a status, or `{ status, sha }` with the clip file's hash (T211). Each new clip file
 * reviewed is one generation attempt (FR-014: an exercise is replaced after 3 failed generations).
 */
export function applyReviews(exercises, reviewBySlug, { on, by }) {
  const changed = [];
  const out = exercises.map((e) => {
    const seen = reviewBySlug.get(e.slug);
    if (!seen) return e;
    const { status, sha } = typeof seen === 'string' ? { status: seen, sha: undefined } : seen;
    const prev = e.video_review;
    if (!prev) {
      changed.push(e.slug);
      return { ...e, video_review: { source: 'generated', status, reviewed_by: by, reviewed_on: on, attempts: 1, ...(sha ? { clip_sha: sha } : {}) } };
    }
    const attempts = prev.attempts ?? 1;
    // A different file from the one last reviewed is a new generation. Reviews recorded before
    // T211 have no hash: their first hash is taken as the clip already counted.
    const newClip = Boolean(sha && prev.clip_sha && sha !== prev.clip_sha);
    if (!newClip && prev.status === status) {
      return sha && !prev.clip_sha ? { ...e, video_review: { ...prev, attempts, clip_sha: sha } } : e;
    }
    changed.push(e.slug);
    return {
      ...e,
      video_review: {
        ...prev, status, reviewed_by: by, reviewed_on: on,
        attempts: newClip ? attempts + 1 : attempts,
        ...(sha ? { clip_sha: sha } : {}),
      },
    };
  });
  return { exercises: out, changed };
}

const isMain = process.argv[1] && resolve(process.argv[1]) === fileURLToPath(import.meta.url);
if (isMain) {
  const here = dirname(fileURLToPath(import.meta.url));
  const args = process.argv.slice(2);
  const flag = (name, fallback) => { const i = args.indexOf(name); return i >= 0 ? args.splice(i, 2)[1] : fallback; };
  const by = flag('--by', 'product owner');
  const on = flag('--on', new Date().toISOString().slice(0, 10));
  const videosDir = resolve(args[0] ?? join(here, '../../design/videos'));
  if (!existsSync(videosDir)) { console.error(`No folder at ${videosDir}`); process.exit(1); }

  const map = JSON.parse(readFileSync(join(here, '../videos/name-map.json'), 'utf8')).exercises;
  const statusBySlug = new Map();
  const unmapped = [];
  for (const d of readdirSync(videosDir, { withFileTypes: true }).filter((x) => x.isDirectory())) {
    const status = reviewStatusForFolder(d.name);
    if (!status) continue;
    for (const f of readdirSync(join(videosDir, d.name)).filter((x) => !x.startsWith('._') && x.endsWith('.mp4'))) {
      const slug = map[f.replace(/\.mp4$/, '')];
      const sha = createHash('sha256').update(readFileSync(join(videosDir, d.name, f))).digest('hex').slice(0, 16);
      if (slug) statusBySlug.set(slug, { status, sha });
      else unmapped.push(`${d.name}/${f}`);
    }
  }
  const path = join(here, 'exercises.json');
  const lib = JSON.parse(readFileSync(path, 'utf8'));
  const { exercises, changed } = applyReviews(lib, statusBySlug, { on, by });
  writeFileSync(path, JSON.stringify(exercises, null, 2) + '\n');
  const count = (s) => exercises.filter((e) => e.video_review?.status === s).length;
  console.log(`${changed.length} reviews recorded. Library: ${count('passed')} passed, ${count('needs_fix')} need a fix, ${exercises.filter((e) => !e.video_review).length} not reviewed.`);
  if (unmapped.length) console.log(`Not exercises in the library (heroes or removed): ${unmapped.join(', ')}`);
  const replace = exercisesToReplace(exercises);
  if (replace.length) console.log(`Replace (3 failed generations, FR-014; T212): ${replace.join(', ')}`);
}
