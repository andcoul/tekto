# Tekto video prompt pack: batch 1

> **Current work (2026-11-23):** clips still to make are in [`videos-to-generate.md`](videos-to-generate.md); clips to redo after the human review are in [`videos-to-fix.md`](videos-to-fix.md). This file is the history of batch 1: the prompts and what happened to each take. The **Now** column shows each clip's state after the human review of 2026-11-23.

| # | File | Now (11-23) |
|---|---|---|
| 01 | `chest-bench-press.mp4` | Needs fix → [to fix](videos-to-fix.md) |
| 02 | `chest-incline-db-press.mp4` | Passed |
| 03 | `chest-push-up.mp4` | Passed |
| 04 | `back-barbell-row.mp4` | Needs fix → [to fix](videos-to-fix.md) |
| 05 | `back-lat-pulldown.mp4` | Passed |
| 06 | `back-pull-up.mp4` | Needs fix → [to fix](videos-to-fix.md) |
| 07 | `legs-back-squat.mp4` | Passed |
| 08 | `legs-romanian-deadlift.mp4` | Passed |
| 09 | `legs-walking-lunge.mp4` | Needs fix → [to fix](videos-to-fix.md) |
| 10 | `legs-goblet-squat.mp4` | Passed |
| 11 | `shoulders-overhead-press.mp4` | Passed |
| 12 | `shoulders-lateral-raise.mp4` | Passed |
| 13 | `arms-db-curl.mp4` | Passed |
| 14 | `arms-rope-pushdown.mp4` | Needs fix → [to fix](videos-to-fix.md) |
| 15 | `core-plank.mp4` | Passed |
| 16 | `core-hanging-leg-raise.mp4` | Passed |
| 17 | `glutes-hip-thrust.mp4` | Needs fix → [to fix](videos-to-fix.md) |
| 18 | `hero-signin.mp4` | Passed |
| 19 | `hero-story-1.mp4` | Passed |
| 20 | `hero-story-2.mp4` | Passed |
| 21 | `hero-session.mp4` | Passed |
| 22 | `hero-live.mp4` | Passed |
| 23 | `hero-formcheck.mp4` | Needs fix → [to fix](videos-to-fix.md) |

There are 23 clips: 17 exercises and 6 screen heroes. The pack also has **photo edits** that recast the existing photos. Each one turns a Tekto photo into a short seamless loop. The casting follows `specs/001-tekto-ai-mvp/research.md` §16.

## How to use

1. **Pick a tool.** Use any image-to-video or text-to-video tool, such as Kling, Runway, Google Veo or Sora.
2. **Start image (optional).** Export the matching still from Figma: page "Brand, components & imagery", section Imagery. Select the rectangle, then Export as PNG at 2x.
   - The current stills don't match the new casting yet, because they are regenerated once Figma is available. Until then, use **text-to-video**: each prompt describes the full scene.
3. **Paste the prompt.** For each clip, paste the **Base style** followed by the clip's prompt. Add the **Negative prompt** if the tool has a field for it.
4. **Settings:**
   - 9:16 vertical, 1080×1920 if possible (at least 720×1280).
   - 5 seconds (4–6 is fine).
   - 24 or 30 fps.
   - Lowest motion or camera-movement setting, with the camera locked.
5. **Save** as MP4 (H.264) with the exact **file name** shown, then send them all to me.
6. **Check before sending.** Same person throughout, the loop's first and last frames match, form looks correct, and there's no text or logo.

## Photo edits: recast existing photos (do this first)

These edit the photos you exported to `design/images/`. **Upload the photo and paste the Edit base, then the photo's line.** Use a tool that edits an uploaded image, for example ChatGPT image editing, Gemini, Photoshop Generative Fill or Midjourney Editor.

> **Edit base:** Edit this photo. Keep everything identical: the exact pose, body position, camera angle, framing, crop, equipment, gym background, outfit, and the dark blue lighting. Only change the person as described below. Realistic skin texture, natural features, and a face that is evenly lit and clearly readable against the dark background, with a soft warm light on the face and the existing cool blue rim light on the edges. No text, no logos, no extra people, no changes to hands or the barbell.

Save each edited image over the original, with the same file name and folder.

### Recast as a Black woman (7)

| File | Edit line |
|---|---|
| `hero/signin.png` | Make her a Black woman in her late 20s with deep brown skin and long braids tied in a high ponytail. Confident, calm expression. |
| `hero/live.png` | Make her a Black woman in her late 20s with medium-brown skin and her hair in a high puff. Focused expression under the bar. |
| `ex/back/barbell-row.png` | Make her a Black woman in her 30s with dark skin and short natural coily hair. |
| `ex/legs/romanian-deadlift.png` | Make her a Black woman in her 20s with brown skin and box braids tied back. |
| `ex/legs/goblet-squat.png` | Make her a Black woman in her 30s with deep brown skin and locs tied up in a bun. |
| `ex/arms/rope-pushdown.png` | Make her a Black woman in her 20s with medium-brown skin and slicked-back hair in a low bun. |
| `ex/glutes/hip-thrust.png` | Make her a Black woman in her 30s with dark skin and cornrows. |

### Recast as a Black man (8)

| File | Edit line |
|---|---|
| `hero/story-1.png` | Make him a Black man in his 30s with deep brown skin, a short fade haircut and a trimmed beard. Chalk dust stays. |
| `hero/session.png` | Make him a Black man in his 30s with dark skin, a shaved head and a short beard. **Also remove the red glow on his left arm: the arm must be lit only by the blue rim light, with natural skin colour.** |
| `avatar/user.png` | Make him a Black man in his early 30s with medium-brown skin, a short twist haircut and a neat beard, warm genuine smile. Keep the head-and-shoulders crop. |
| `ex/chest/bench-press.png` | Make him a Black man in his 30s with dark skin and a buzz cut. |
| `ex/back/lat-pulldown.png` | Make him a Black man in his 20s with brown skin and short locs. |
| `ex/legs/back-squat.png` | Make him a Black man in his 30s with deep brown skin, a shaved head and a full beard. |
| `ex/arms/db-curl.png` | Make him a Black man in his 20s with medium-brown skin, a high-top fade and a light beard. |
| `ex/core/plank.png` | Make him a Black man in his 30s with dark skin and a short fade. |

### Keep as they are (9)

`hero/story-2`, `hero/formcheck`, `ex/chest/incline-db-press`, `ex/chest/push-up`, `ex/back/pull-up`, `ex/legs/walking-lunge`, `ex/shoulders/overhead-press`, `ex/shoulders/lateral-raise`, `ex/core/hanging-leg-raise`.

That gives 15 of 24 Black leads (7 women, 8 men). Every person keeps their gender, so the onboarding screens built in Figma still match.

### Check before you save
- The face looks like a real person, not plastic. Skin tone is even, with no grey or ashy cast in the dark lighting.
- Hands, fingers, barbell and plates are unchanged and not warped.
- The pose is exactly the same, especially in the exercise photos, because the form must stay correct.

**For the videos below:** if you animate these edited photos (image-to-video), the person in the photo wins. Start the prompt with "The same athlete as in the image" and drop the casting words.

---

## Still photos (use the same prompts)

Use this section to make the **photos** with the new casting in any image tool (for example ChatGPT, Midjourney or Ideogram).

- Paste the **Still base style** below, then the clip's prompt.
- Ignore the motion and rep wording in the prompt. The photo shows the **hardest point of the movement**: the bottom of the squat, the bar at the chest, the top of the hip thrust, and so on.
- Save as PNG with the same name but `.png` (for example `legs-back-squat.png`) in `design/images/`.
- One more photo is needed, which has no clip: **`avatar-user.png`**, a head-and-shoulders portrait of a smiling Black man in his 30s, square 1:1, for the profile screens.

> Still base style: Photoreal vertical 4:5 fitness photograph, 35mm lens at chest height. A dark, moody premium gym: near-black charcoal background (#0F1014) with soft haze. Lighting is a warm key light on the athlete's face and body, plus a cool pale-blue rim light (#9DB8FF) outlining the silhouette, keeping deep skin tones rich, detailed and well exposed. Fitted gym clothing in black, charcoal or slate grey. Matte black equipment. Single athlete, sharp focus, no text, no logos, no watermarks, no yellow, no red.

## Base style (paste first, every time)

> Cinematic vertical 9:16 fitness footage, photoreal, shot on a 35mm lens at chest height, locked-off tripod camera with no camera movement. A dark, moody premium gym: near-black charcoal background (#0F1014) with soft haze. Lighting is a warm key light on the athlete's face and body, plus a cool pale-blue rim light (#9DB8FF) outlining the silhouette, keeping deep skin tones rich, detailed and well exposed against the dark background. Fitted gym clothing in black, charcoal or slate grey. Matte black equipment. Calm, controlled, slow tempo. Seamless loop: the final frame matches the first frame. Single athlete, no other people. No text, no logos, no brand marks, no watermarks.

## Negative prompt

> text, captions, logos, brand names, watermark, yellow, red, neon, extra limbs, extra fingers, distorted hands, warped barbell, bending bar, morphing weights, face changing, camera shake, zoom, cuts, crowd, mirror reflections, rounded lower back, knees caving inward, jerky motion, slow motion blur, overexposed skin, underexposed face

---

## Exercises

The exercises show 2 reps unless noted, with a tempo of about 2 seconds down and 1 second up. Each clip starts and ends in the same position so it loops.

### Chest

**01 · `chest-bench-press.mp4`** (Black man, 30s) · *needs a redo: see batch 2*
> A muscular Black man in his 30s lies on a flat bench, feet planted, performing a barbell bench press. Side three-quarter view from the foot end. He lowers the bar under control to mid-chest, elbows about 45 degrees from the torso, then presses up to straight arms over the shoulders. Two smooth reps, starting and ending at lockout.

**02 · `chest-incline-db-press.mp4`** (woman, East Asian, 20s)
> A fit East Asian woman in her 20s sits on an incline bench at 30 degrees holding two dumbbells at upper-chest height. Front three-quarter view. She presses both dumbbells up and slightly together over her shoulders, then lowers them slowly to the start. Two controlled reps, starting and ending with the dumbbells at the chest.

**03 · `chest-push-up.mp4`** (Black woman, 20s)
> A strong Black woman in her 20s with braided hair tied back performs push-ups on a dark rubber gym floor. Side view at floor level. Body in one straight line from head to heels, hands under the shoulders. She lowers her chest to just above the floor, then pushes back up to straight arms. Two reps, starting and ending at the top.

### Back

**04 · `back-barbell-row.mp4`** (Black woman, 30s)
> A Black woman in her 30s with short natural hair performs a bent-over barbell row. Side view. Hips hinged back, flat back at about 45 degrees, knees soft. She pulls the bar to her lower ribs, squeezing her shoulder blades, then lowers it to straight arms. Two reps, flat back throughout.

**05 · `back-lat-pulldown.mp4`** (Black man, 20s)
> A lean, athletic Black man in his 20s sits at a lat pulldown machine, gripping a wide bar overhead. Rear three-quarter view showing his back. He pulls the bar down to his upper chest, elbows driving down, then lets it rise under control to straight arms. Two reps.

**06 · `back-pull-up.mp4`** (man, Latino, 30s)
> A muscular Latino man in his 30s hangs from a black pull-up bar with an overhand grip. Front three-quarter view from below. He pulls his chin above the bar, then lowers himself slowly to a full hang. Two reps, no swinging.

### Legs

**07 · `legs-back-squat.mp4`** (Black man, 30s)
> A powerful Black man in his 30s performs a barbell back squat in a squat rack, bar across his upper back. Side three-quarter view. He sits down and back until his thighs pass parallel, knees tracking over his toes, chest up, then drives up to standing. Two reps, starting and ending standing tall.

**08 · `legs-romanian-deadlift.mp4`** (Black woman, 20s)
> An athletic Black woman in her 20s holds a barbell at her thighs for a Romanian deadlift. Side view. Knees slightly bent, she pushes her hips back and lowers the bar along her legs to mid-shin with a flat back, then stands up by driving her hips forward. Two reps.

**09 · `legs-walking-lunge.mp4`** (woman, South Asian, 30s)
> A fit South Asian woman in her 30s holds a dumbbell in each hand and performs lunges in place. Side view. She steps forward and lowers until both knees reach about 90 degrees, back knee just above the floor, then pushes back to standing. One rep on each leg, ending where she started.

**10 · `legs-goblet-squat.mp4`** (Black man, 20s)
> A Black man in his 20s holds a black kettlebell at his chest with both hands for a goblet squat. Front three-quarter view. Elbows inside his knees, he squats deep with his chest up, then stands. Two reps.

### Shoulders

**11 · `shoulders-overhead-press.mp4`** (Black woman, 30s)
> A strong Black woman in her 30s with locs tied up stands holding a barbell at her collarbones for a standing overhead press. Front three-quarter view. Core braced, she presses the bar straight overhead to lockout, head moving through, then lowers it back to her shoulders. Two reps.

**12 · `shoulders-lateral-raise.mp4`** (man, white, 20s)
> A fit white man in his 20s stands holding light dumbbells at his sides for lateral raises. Front view. Slight bend in the elbows, he raises both arms out to the sides to shoulder height, then lowers them slowly. Two reps.

### Arms

**13 · `arms-db-curl.mp4`** (Black man, 30s)
> A muscular Black man in his 30s stands holding dumbbells at his sides, palms forward, for biceps curls. Front three-quarter view. Elbows pinned to his sides, he curls both dumbbells to his shoulders, then lowers them slowly to full extension. Two reps.

**14 · `arms-rope-pushdown.mp4`** (Black woman, 20s)
> A toned Black woman in her 20s faces a cable machine holding a rope attachment at chest height for a triceps pushdown. Side three-quarter view. Elbows at her sides, she pushes the rope down and spreads it apart at the bottom, then lets it rise to the start. Two reps.

### Core

**15 · `core-plank.mp4`** (woman, Middle Eastern, 30s)
> A fit Middle Eastern woman in her 30s holds a forearm plank on a dark rubber gym floor. Side view at floor level. Elbows under her shoulders, body in one straight line. The pose is held steadily, with only calm breathing and subtle muscle tension visible. No rep movement. Loop of a steady hold.

**16 · `core-hanging-leg-raise.mp4`** (Black man, 20s)
> An athletic Black man in his 20s hangs from a black pull-up bar for a hanging leg raise. Side view. Without swinging, he raises his straight legs until they are parallel to the floor, then lowers them slowly to a dead hang. Two reps.

### Glutes

**17 · `glutes-hip-thrust.mp4`** (Black woman, 30s)
> A strong Black woman in her 30s sits with her upper back against a flat bench, a padded barbell across her hips, for a barbell hip thrust. Side view. Feet flat, she drives her hips up until her torso and thighs form a straight line, pauses briefly at the top, then lowers. Two reps.

---

## Screen heroes

These are mood loops behind text. There is subtle motion only. Keep the **lower 40% of the frame darker and calm**, because that's where the titles and buttons sit.

**18 · `hero-signin.mp4`** (Black woman, 20s) · screen 1.02 Sign in
> A confident Black woman in her 20s stands in a dark gym, chalking her hands, then looks up toward the camera with calm focus. Waist-up, centred in the upper part of the frame. Chalk dust drifts softly through the blue rim light.

**19 · `hero-story-1.mp4`** (Black man, 30s) · screen 1.03 Value story 1
> A Black man in his 30s sits on a bench between sets, breathing, glancing at a phone in his hand whose screen glows softly. The phone screen is plain light with no readable text. Haze drifts behind him. Upper body, upper half of the frame.

**20 · `hero-story-2.mp4`** (woman, Latina, 20s) · screen 1.04 Value story 2
> A Latina woman in her 20s performs one slow, controlled kettlebell deadlift in a dark gym, then holds at the top. Full body, three-quarter view.

**21 · `hero-session.mp4`** (Black woman, 30s) · screen 2.02 Session preview and home card
> A Black woman in her 30s steps into a squat rack and sets her hands on the barbell, ready to unrack it. She takes a breath. Three-quarter rear view, with the rack lit by the blue rim light. Her skin tones are natural, with no red tint.

**22 · `hero-live.mp4`** (Black man, 20s) · screen 2.03 Live session
> A Black man in his 20s performs one slow, controlled barbell back squat. Side three-quarter view, full body, upper two thirds of the frame.

**23 · `hero-formcheck.mp4`** (man, East Asian, 30s) · screen 2.06 Form check
> An East Asian man in his 30s performs one bodyweight squat facing a phone propped on the floor in front of him, its camera pointing at him. Front three-quarter view, full body. The phone has no visible brand.

---

## Totals

There are 23 clips. 14 have Black leads (7 men, 7 women) and 9 have leads from other backgrounds. The profile photo stays a still image, so there's no clip for it.

## Notes

- If a hand, the bar or a face warps, regenerate the clip; don't send it. AI video often bends the barbell.
- **Form check:**
  - AI clips are fine for design and mood.
  - Before any clip is used as an **instruction video** in the app, a coach must check the form.
  - The long-term plan is real filmed footage (content task T022).
