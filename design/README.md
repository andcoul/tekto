# Tekto design

All design work for the Tekto app: brand, screens, photos and the prompts used to make them.

## Links

| What | Where |
|---|---|
| App tour and clickable prototype (v16, 2026-12-26) | https://claude.ai/artifact/2TPDSPzsfgC9Y99e8qf7mn. Tabs Home · Feed · Library · Profile; stages include the plan library (5.05–5.06), Feed and Friends (7.06, 7.01, 3.05, 7.02), Recovery and Focus muscles (7.03–7.04) and Help & support (7.05). Add `#try` to open the prototype, or `#try-201` to start on a given screen (here 2.01). (private; share it from its Share menu). A local copy is in `app-tour/`. |
| MVP tour, proposal 5 (**confirmed 2026-12-26: the design to build from**) | https://claude.ai/artifact/SJKgN9RigMsvjt1noyjZTq. 63 screens and states with native controls, roadmap, reasons, Progress tab, monthly report, 14-day trial proposal, calm steel and navy palette, dark, light and larger text; add `#s-live` to open a screen. Private. Local copy: `app-tour/mvp.html` with `mvp.css`, `mvp-data.js`, `mvp-fun.js`, `mvp-screens.js`, `mvp-tour.js` and `font/`; it needs a local web server or a browser that opens local scripts. |
| Figma file: mood board, research, onboarding screens, components, photos | https://www.figma.com/design/HVh5cpvoaxvWq1287kA6vC |

## Folders

| Folder | Contents |
|---|---|
| `app-tour/` | The tour page (`index.html`). Open it in a browser. `ob/` holds the 16 onboarding screens cut from the Figma export, `img/` the photos and brand sheets it uses, and `vid/` small copies of the video loops that replace the large photos. |
| `brand/` | The logo as a vector file (`tekto-mark.svg`), the app icon at 1024 px (dark and light versions) and the mark on a transparent background. |
| `logo/` | The logo sheet exported from Figma: mark, lockup, sizes, app icons and the coach avatar. |
| `components/` | The components sheet exported from Figma: status bar, buttons and tab bar. |
| `images/` | The 24 photos: `hero/` (6 screen photos), `avatar/` (profile photo), `ex/<category>/` (17 exercises), and `Imagery.png` showing them all on one sheet. |
| `Onboarding to first plan/` | Figma export of stage 1, screens 1.01–1.16, as one image. |
| `video-work.md` | **Start here for video work**: where things stand, folders, and what is no longer needed. |
| `videos-to-generate.md` | Every clip still to generate (5 redos, 51 new, 31 second angles) with its latest prompt, settings and the methods that fixed hard clips. |
| `videos-to-fix.md` | Every clip in the app that needs a redo after the human review (51), with its previous prompt and a line for what to fix. |
| `video-prompts.md` | Batch 1, done and frozen: the prompts that made the 23 clips in use, plus the photo-recast prompts. |
| `video-prompts-batch-2.md` | Batch 2, done 2026-11-18: 22 new exercise clips, the bench press redo, and redos of its own (Part C). Frozen; the dropped dead bug is replaced in batch 3. Its rules say what may be changed and what must stay; its tracker shows each clip's status. |
| `video-prompts-batch-3.md` | Batch 3, delivered 2026-11-19 (31 of 32 in the library; the diamond push-up needs a redo): 32 clips covering bands, barbell, dumbbell, kettlebell, cable and machines, and bodyweight, including the dead bug's replacement. It has the same rules and tracker, plus lessons from batches 1 and 2. |
| `video-prompts-batch-5.md` | Batch 5: the 31 second-angle clips (102–132) for the form-check lifts and their variants. |
| `video-prompts-batch-6.md` | Batch 6 (2026-11-21; 2 duplicates removed 2026-11-22): 73 clips (133–205) for modern gym equipment — 12 Smith machine, plate-loaded and selectorized machines, trap bar, landmine, suspension, cable and 6 adductor moves. Generated from `content/exercises/pending-batch-6.js` by `make-batch6-brief.js`; each exercise enters the library with `promote.js` after its clip passes review. |
| `video-prompts-batch-4.md` | Batch 4, 14 of 23 delivered; the triceps pushdown (89) was merged into the rope pushdown as a duplicate on 2026-11-21. Originally: 23 of the exercises gym members use most that Tekto lacks (decline bench, T-bar row, barbell and preacher curls, hack squat, crunch and others). It has the same rules and tracker. |
| `videos/` | The 114 generated clips (108 exercises, 6 screens), sorted by the human review (T141) into `Passed/` (58 exercises, 5 screens) and `Need Fix/` (50 exercises, the form-check screen, and the removed triceps pushdown). `cd content/videos && node ingest.js` checks and converts them from both folders; `cd content/exercises && node record-review.js` records the review in `exercises.json`. |
| `tools/` | `render-icon.swift` draws the app icon at any size. `crop-screens.swift` cuts a Figma stage export into single screens. |

## Design rules

- **Theme:** dark first, with a light theme that follows the system setting (Constitution VI). Home, photo cards and clips stay dark in both.
- **Colours (Copper, approved 2026-12-28).** One accent, taken from the warm skin tones in the photos. The app's source is `mobile/lib/core/theme/app_theme.dart`; change both together.

  | Name | Dark | Light | Token | Used for |
  |---|---|---|---|---|
  | **Copper** | `#F2A274` | `#94461C` | `tint` | main action, selection, progress |
  | On copper | `#21120A` | `#FFFFFF` | `on` | text and icons on copper |
  | Copper tint | `#38251A` | `#FBE3D3` | `soft` | selected card |
  | Background | `#0D0B0A` | `#F8F4EF` | `bg` | screens |
  | Card | `#1B1816` | `#FFFFFF` | `group` | cards and lists |
  | Input | `#2B2623` | `#ECE6DF` | `fill` | inputs, secondary buttons |
  | Line | `#38322E` | `#E3DCD4` | `sep` | hairlines |
  | Text | `#F9F4EE` | `#1B1613` | `text` | main text |
  | Quiet text | `#B5ABA2` | `#655A51` | `text2` | secondary text |
  | Pale gold | `#E9D3A2` | `#7D612A` | `warm` | achievements and weak spots only |
  | Green | `#8FDDB4` | `#12694A` | `good` | improvement |
  | Red | `#FF9A8F` | `#B32D2D` | `bad` | errors and deleting |

  Copper is lighter and more orange than classic terracotta (`#E2725B`). It replaces Midnight & Glacier, steel and navy, and the lime trial. `app-tour/` still shows older colours.
- **Never use** yellow, red LED or dot-matrix displays.
- **Type:** Bricolage Grotesque for titles (ExtraBold uppercase over photos), Geist for interface text and numbers, Geist Mono for small labels.
- **Layout:** follow Ladder's structure and behaviour, with Tekto's own identity. Never copy Ladder, Fitbod or Any Distance logos, colours or footage.
- **Body figure:** muscle maps and muscle tiles use one anatomical figure (left half mirrored), lit in copper by level; the same shapes are in the tour (`fig()`) and the app (`mobile/lib/shared/widgets/muscle_figure.dart`).
- **Social:** friends are shown with their photo or an initials avatar; scores sit in rings (not hexagons); no red for falling scores or tired muscles (quiet text and copper instead).
- **Casting:** at least half of each photo or video set shows Black men and women in lead roles. Lighting is a warm key light plus a cool blue rim light, so deep skin tones read well on the dark background. See `specs/001-tekto-ai-mvp/research.md` §16.

## Regenerating

- **App icons:** run `swiftc -O design/tools/render-icon.swift -o /tmp/icon`, then for each size run `/tmp/icon <out.png> <px> 0.62 gradient 0`.
  - Android adaptive foreground: `/tmp/icon <out.png> <px> 0.413 none 1`.
- **Screens from a Figma export:** run `swiftc -O design/tools/crop-screens.swift -o /tmp/crop`, then `/tmp/crop <stage.png> <out.jpg> <x> <y> <w> <h> <outWidth>`.
  - In the onboarding export, screen *i* is at x = 200 + 930·i, y = 723, size 786×1704.
