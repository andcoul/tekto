#!/usr/bin/env node
/**
 * Uploads the finished clips (out/<slug>/loop.mp4) to the public Storage bucket `exercise-videos` and
 * points `video_front_url` at it, so the app plays real videos before Cloudflare Stream exists. Run
 * after content/exercises/seed-exercises.js.
 *   SUPABASE_URL=... SUPABASE_SERVICE_ROLE_KEY=... node content/videos/storage-videos.js [--remote] [--missing]
 * --remote is needed for any server that is not on this computer. For a phone on a local server also
 * set PUBLIC_URL=http://<mac>.local:54331.
 */
import { existsSync, readFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const { SUPABASE_URL = '', SUPABASE_SERVICE_ROLE_KEY: key, PUBLIC_URL = SUPABASE_URL } = process.env;
if (!key || (!process.argv.includes('--remote') && !['127.0.0.1', 'localhost'].includes(new URL(SUPABASE_URL).hostname))) {
  console.error('❌ Set SUPABASE_URL and SUPABASE_SERVICE_ROLE_KEY; add --remote for a server that is not on this computer.');
  process.exit(1);
}
const out = join(dirname(fileURLToPath(import.meta.url)), 'out');
const auth = { apikey: key, Authorization: `Bearer ${key}` };
const json = { ...auth, 'Content-Type': 'application/json' };
// Uploads over the internet drop now and then: three tries each.
const request = async (url, options, tries = 3) => {
  try {
    return await fetch(url, options);
  } catch (e) {
    if (tries === 1) throw e;
    return request(url, options, tries - 1);
  }
};
const ok = async (res) => {
  if (!res.ok) throw new Error(`${res.url}: ${res.status} ${await res.text()}`);
  return res;
};
await request(`${SUPABASE_URL}/storage/v1/bucket`, {
  method: 'POST', headers: json, body: JSON.stringify({ id: 'exercise-videos', name: 'exercise-videos', public: true }),
});
const rows = await (await ok(await request(
  `${SUPABASE_URL}/rest/v1/exercises?select=slug,video_front_url,captions_en_url,captions_fr_url`, { headers: auth }))).json();
const local = (url) => PUBLIC_URL + new URL(url).pathname;
let videos = 0;
const queue = [...rows];
await Promise.all(Array.from({ length: 4 }, async () => {
  for (let r = queue.pop(); r; r = queue.pop()) {
    const change = {};
    for (const k of ['captions_en_url', 'captions_fr_url']) {
      if (r[k].includes('/storage/v1/object/public/')) change[k] = local(r[k]);
    }
    const file = join(out, r.slug, 'loop.mp4');
    if (existsSync(file) && !(process.argv.includes('--missing') && r.video_front_url?.includes('/exercise-videos/'))) {
      await ok(await request(`${SUPABASE_URL}/storage/v1/object/exercise-videos/${r.slug}.mp4`, {
        method: 'POST', headers: { ...auth, 'Content-Type': 'video/mp4', 'x-upsert': 'true' }, body: readFileSync(file),
      }));
      change.video_front_url = `${PUBLIC_URL}/storage/v1/object/public/exercise-videos/${r.slug}.mp4`;
      videos++;
    }
    await ok(await request(`${SUPABASE_URL}/rest/v1/exercises?slug=eq.${r.slug}`, {
      method: 'PATCH', headers: json, body: JSON.stringify(change),
    }));
  }
}));
console.log(`✅ ${rows.length} exercises, ${videos} videos`);
