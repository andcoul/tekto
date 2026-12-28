# Video work: overview (updated 2026-11-23)

Start here. The work itself is in two files:

- **[`videos-to-generate.md`](videos-to-generate.md)**: every clip that does not exist yet, with its latest prompt (87 clips).
- **[`videos-to-fix.md`](videos-to-fix.md)**: every clip in the app that did not pass the human review, with its previous prompt (51 clips).

The batch files (`video-prompts.md`, `video-prompts-batch-2.md` … `-6.md`) and `manual-prompts.md` are the **history**: the prompts that made each clip and what happened to each take. Their **Now** column shows each clip's state.

**Every clip is generated with AI.** No filming in this version (decision 2026-11-23); filming may come with a later version of the app.

## Where things stand

| | Clips |
|---|---|
| Library exercises with a clip | **108** |
| Passed the human review (`videos/Passed/`) | **58** exercises + 5 screen clips |
| Need a fix (`videos/Need Fix/`) → [to fix](videos-to-fix.md) | **50** exercises + the form-check screen clip |
| To generate → [to generate](videos-to-generate.md) | **5** redos + **51** new exercises + **31** second angles |

**Library when everything is done:** 108 + 56 new = **164 exercises**, past the 150 target (FR-013, Gate 1). Only clips that passed the review can ship: `validate.js --production` refuses the others (T141).

**Order:** fix the 51 (the app already uses them), then the 7 easier new clips, then the redos and the 44 harder new clips, then the second angles (each matches its final main clip).

## Folders

| Folder | What goes there |
|---|---|
| `design/models test videos/incoming/` | New takes waiting for review |
| `design/videos/Passed/` | Clips that passed the human review |
| `design/videos/Need Fix/` | Clips that need a redo |
| `design/models test videos/first-takes/` | Rejected takes and raw downloads |

After moving clips between `Passed/` and `Need Fix/`, run `cd content/exercises && node record-review.js` to record the review, then `cd content/videos && node ingest.js`.

## No longer needed (do not generate)

| Clip | Why |
|---|---|
| Batch 2 #42 `core-dead-bug.mp4` | Dropped after 8 tries; replaced by the reverse crunch |
| Batch 4 #80 `back-t-bar-row.mp4` | Merged into batch 6 `back-landmine-row.mp4` (same movement) |
| Batch 4 #89 `arms-triceps-pushdown.mp4` | Duplicate of the rope pushdown; removed from the library 2026-11-21 (the old file is still in `Need Fix/`; the ingest lists it as not in the library) |
| Smith machine inverted row (batch 6) | Duplicate: the inverted row is already on a Smith bar |
| Frog pump (batch 6) | Duplicate of the glute bridge |
| Weighted pull-up | Needs a dip belt, which is not in the equipment list |
