# Tekto design

All design work for the Tekto app: brand, screens, photos and the prompts used to make them.

## Links

| What | Where |
|---|---|
| App tour and clickable prototype (v16, 2026-12-26) | https://claude.ai/artifact/2TPDSPzsfgC9Y99e8qf7mn. Tabs Home · Feed · Library · Profile; stages include the plan library (5.05–5.06), Feed and Friends (7.06, 7.01, 3.05, 7.02), Recovery and Focus muscles (7.03–7.04) and Help & support (7.05). Add `#try` to open the prototype, or `#try-201` to start on a given screen (here 2.01). (private; share it from its Share menu). A local copy is in `app-tour/`. |
| **The app's design (2026-12-30)** | https://claude.ai/artifact/WW8mZEhkKh4An9aLrphy5F. The owner's own artifact: brand sheet and ten screens. See Design rules. Private. |
| MVP tour, proposal 5 (confirmed 2026-12-26; for content and flows only since 2026-12-28) | https://claude.ai/artifact/SJKgN9RigMsvjt1noyjZTq. 63 screens and states with native controls, roadmap, reasons, Progress tab, monthly report, 14-day trial proposal, calm steel and navy palette, dark, light and larger text; add `#s-live` to open a screen. Private. Local copy: `app-tour/mvp.html` with `mvp.css`, `mvp-data.js`, `mvp-fun.js`, `mvp-screens.js`, `mvp-tour.js` and `font/`; it needs a local web server or a browser that opens local scripts. |
| Figma file: mood board, research, onboarding screens, components, photos | https://www.figma.com/design/HVh5cpvoaxvWq1287kA6vC |

## Folders

| Folder | Contents |
|---|---|
| `app-tour/` | The tour page (`index.html`). Open it in a browser. `ob/` holds the 16 onboarding screens cut from the Figma export, `img/` the photos and brand sheets it uses, and `vid/` small copies of the video loops that replace the large photos. |
| `brand/` | The symbol as a vector file (`tekto-mark.svg`), the app icon at 1024 px (dark and light versions) and the symbol on a transparent background. Drawn by `app-icon.mjs`. |
| `logo/` | The first logo sheet exported from Figma (its colours are out of date): mark, lockup, sizes, app icons and the coach avatar. |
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
| `tools/` | `render-icon.swift` drew the icon until 2026-12-30 (now `app-icon.mjs`). `crop-screens.swift` cuts a Figma stage export into single screens. |

## Design rules

- **The design to follow (2026-12-30):** the owner's own artifact "Tekto gym app screens", https://claude.ai/artifact/WW8mZEhkKh4An9aLrphy5F (private). It holds the brand sheet (logo, colours, type, shapes, components) and the screens Welcome, Home, Gallery, Library, Exercise, Live workout, Form check, Coach, Progress and Go Pro. Screens it does not show (sign-in, quiz, plan, settings, profile and others) use the same parts. It replaces the copper look and everything before it; `app-tour/` still shows older looks and is kept for its content and flows.
- **Theme:** dark. The app opens dark on every phone; Settings also offers System and Light (Constitution VI). Pages that open on a photo or a clip are dark in both.
- **Colours.** Named after gym steel. The app's source is `mobile/lib/core/theme/app_theme.dart`; change both together. The greys are further apart than in the artifact, because the owner found them too close to read on a phone (2026-12-30); `mobile/test/unit/contrast_test.dart` checks the contrast in both modes.

  | Name | Colour | Used for |
  |---|---|---|
  | **Carbon** | `#07090B` | screen background; text on Chalk and yellow |
  | **Rack** | `#171B20` | cards, chips that are off, the tab bar (the app icon keeps `#1B2127`) |
  | **Steel** | `#333C45` | second buttons, inputs, lines |
  | **Iron** | `#75828D` | past data, days to come and empty plates; never text |
  | **Haze** | `#C3CBD1` | secondary text |
  | **Chalk** | `#F4F4F0` | headlines, numbers and whatever is selected |
  | **Bumper yellow** | `#FFD21F` | the one thing to do on a screen, and today; never decoration |
  | Error | `#FF9A8F` | errors and deleting only |

  In light mode the same steel is turned round: light grey pages (`#ECEEEF`), white cards, Carbon text, `#38414A` for secondary text, and Mist, Wire and Zinc for inputs, lines and bars; yellow stays for the main action.
- **Type:** one family, Archivo (SIL OFL 1.1), with its width and weight axes. Titles, numbers and buttons are narrow (width 62 to 68), black and slanted, in capitals; text is upright at normal width. `ArchivoCaps-Italic.ttf` draws small letters as capitals, so the app keeps normal words for screen readers. Style names are in `AppText`.
- **Shapes:** a lean of about 12 degrees everywhere: slanted buttons, chips and small photos, photos and tiles cut on the diagonal. No round corners. One plate (`LevelPlates`, `WeekBar`, `WeekPlates`) stands for one level, one day or one workout.
- **Building blocks:** `mobile/lib/shared/widgets/look.dart` (buttons, titles, cuts, photos, plates) and `tek.dart` (rows, groups, fields, chips). Use these; do not style a screen by hand.
- **Text that grows:** titles shrink before they cut a word (`FitTitle`, `WholeWords`); from 1.4 times the text size rows stack (`largeText`). Tests load the real fonts (`mobile/test/flutter_test_config.dart`), so "does it fit" is measured with the real letters.
- **Pictures:** equipment pictures from the design (`mobile/assets/images/look/`) on Welcome, sign-in, Home, plans and Go Pro. Photos and clips of people keep their own light and dark but take the design's cool grey (`photo_focus.dart`), so the library reads as one set.
- **Muscles:** effort bars per muscle on the exercise page; the body figure (`muscle_figure.dart`) lights muscles from Iron to Chalk.
- **Form check:** the camera shows the joints with lines, the judged joint in yellow and its level; this is the only place where anything is drawn on a body.
- **Social:** friends are shown with their photo or initials; no red for falling scores or tired muscles.
- **Casting:** at least half of each photo or video set shows Black men and women in lead roles. See `specs/001-tekto-ai-mvp/research.md` §16.
- **Never:** emoji, points or badges drawn on people (except the form check), other apps' logos, colours or footage.

## Regenerating

- **App icons and `brand/`:** `node design/app-icon.mjs` writes every size for iOS and Android.
- **Title font:** `node design/caps-font.mjs <Archivo-Italic.ttf> <out.ttf>`.
- **Screens from a Figma export:** run `swiftc -O design/tools/crop-screens.swift -o /tmp/crop`, then `/tmp/crop <stage.png> <out.jpg> <x> <y> <w> <h> <outWidth>`.
  - In the onboarding export, screen *i* is at x = 200 + 930·i, y = 723, size 786×1704.
