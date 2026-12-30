import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/widgets.dart';

/// Where the person starts in each bundled photo, as a share of its height. Photos not listed
/// start at the very top. Wide crops begin just above this point, so a head is never cut off and
/// no empty wall fills the frame.
const _top = <String, double>{
  'ab-wheel-rollout': .39,
  'arnold-press': .11,
  'back-extension': .12,
  'band-face-pull': .15,
  'band-lateral-walk': .08,
  'band-pull-apart': .01,
  'band-row': .26,
  'band-triceps-pushdown': .20,
  'barbell-row': .01,
  'barbell-skull-crusher': .21,
  'barbell-squat': .17,
  'bench-dip': .23,
  'bench-press': .16,
  'bodyweight-lunge': .17,
  'bodyweight-squat': .12,
  'bulgarian-split-squat': .16,
  'cable-crunch': .61,
  'cable-fly': .11,
  'cable-kickback': .16,
  'cable-lateral-raise': .11,
  'cable-pull-through': .07,
  'calf-raise': .01,
  'chest-dip': .13,
  'close-grip-bench-press': .13,
  'concentration-curl': .01,
  'crunch': .42,
  'curtsy-lunge': .16,
  'deadlift': .09,
  'decline-bench-press': .22,
  'deficit-deadlift': .13,
  'dumbbell-bench-press': .17,
  'dumbbell-floor-press': .30,
  'dumbbell-fly': .16,
  'dumbbell-lunge': .14,
  'dumbbell-pullover': .21,
  'dumbbell-rdl': .20,
  'dumbbell-row': .16,
  'dumbbell-shoulder-press': .38,
  'dumbbell-split-squat': .12,
  'dumbbell-step-up': .07,
  'face-pull': .11,
  'front-raise': .15,
  'front-squat': .15,
  'glute-bridge': .36,
  'goblet-squat': .26,
  'hack-squat': .24,
  'hip-thrust': .24,
  'incline-bench-press': .15,
  'incline-dumbbell-curl': .22,
  'incline-dumbbell-press': .12,
  'incline-push-up': .25,
  'inverted-row': .30,
  'kettlebell-swing': .01,
  'lat-pulldown': .20,
  'lateral-raise': .15,
  'leg-extension': .04,
  'leg-press': .20,
  'lying-leg-curl': .25,
  'machine-chest-press': .11,
  'pallof-press': .09,
  'pause-squat': .16,
  'pec-deck': .19,
  'pendlay-row': .20,
  'plank': .38,
  'preacher-curl': .05,
  'pull-up': .10,
  'push-press': .07,
  'push-up': .26,
  'rack-pull': .08,
  'rear-delt-fly': .20,
  'reverse-crunch': .31,
  'reverse-curl': .08,
  'reverse-pec-deck': .15,
  'romanian-deadlift': .10,
  'rope-pushdown': .01,
  'russian-twist': .09,
  'seated-cable-row': .15,
  'seated-leg-curl': .17,
  'side-plank': .24,
  'single-leg-hip-thrust': .12,
  'single-leg-rdl': .28,
  'sit-up': .29,
  'skull-crusher': .21,
  'smith-close-grip-bench-press': .07,
  'smith-incline-press': .03,
  'smith-lunge': .17,
  'smith-machine-bench-press': .09,
  'smith-machine-squat': .10,
  'smith-romanian-deadlift': .07,
  'smith-shoulder-press': .28,
  'spider-curl': .12,
  'straight-arm-pulldown': .17,
  'sumo-deadlift': .19,
  'suspension-biceps-curl': .20,
  'trap-bar-deadlift': .13,
  'upright-row': .05,
  'z-press': .30,
};

/// Alignment that starts a cover crop of [asset] just above the person. [clear] is space covered
/// by the status bar.
Alignment photoFocus(String asset, double width, double height, {double clear = 0}) {
  final name = asset.split('/').last.split('.').first;
  final full = width * 4 / 3; // photo height once it fills the width
  final spare = full - height;
  if (!spare.isFinite || spare <= 0) return Alignment.center;
  final offset = ((_top[name] ?? 0) * full - clear - 14).clamp(0.0, spare);
  return Alignment(0, 2 * offset / spare - 1);
}

/// Turns the photos and clips of people into the cool grey of the design: this hue, with the light
/// and dark of the picture.
const coolGrey = ColorFilter.mode(_grey, BlendMode.color);
const _grey = Color(0xFF767B80);

/// [child] (a clip) in the design's cool grey.
class CoolGrey extends StatelessWidget {
  const CoolGrey({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => ColorFiltered(colorFilter: coolGrey, child: child);
}

/// Bundled photo filling its box from just above the person. Pictures of the design itself
/// (assets/images/look) already have their colours and are centred.
class FocusPhoto extends StatelessWidget {
  const FocusPhoto(this.asset, {super.key, this.width, this.height, this.clear = 0, required this.fallback});
  final String asset;
  final double? width, height;
  final double clear;
  final Widget Function(BuildContext) fallback;

  bool get _own => !asset.contains('/look/');

  Widget _image(BuildContext context, double w, double h) => Image.asset(
        asset,
        color: _own ? _grey : null,
        colorBlendMode: _own ? BlendMode.color : null,
        // Decoded at the size it is shown, so a shelf of photos stays light on memory.
        cacheWidth: _own ? _decodeWidth(w, h, MediaQuery.devicePixelRatioOf(context)) : null,
        width: width,
        height: height,
        fit: BoxFit.cover,
        alignment: _own ? photoFocus(asset, w, h, clear: clear) : Alignment.center,
        excludeFromSemantics: true,
        errorBuilder: (context, _, __) => fallback(context),
      );

  @override
  Widget build(BuildContext context) => width != null && height != null
      ? _image(context, width!, height!)
      : LayoutBuilder(builder: (context, box) => _image(context, box.maxWidth, box.maxHeight));

  int? _decodeWidth(double w, double h, double ratio) {
    final width = math.max(w, h * 3 / 4) * ratio;
    return width.isFinite && width > 0 ? width.ceil() : null;
  }
}

/// Where the whole movement (person and equipment) starts and ends in each exercise clip, in percent
/// of its height, measured over the full clip (2026-12-29).
const _clipSpan = <String, (int, int)>{
  'ab-wheel-rollout': (45, 65),
  'arnold-press': (14, 95),
  'back-extension': (22, 84),
  'band-chest-press': (15, 98),
  'band-curl': (13, 97),
  'band-face-pull': (25, 87),
  'band-lateral-walk': (18, 90),
  'band-overhead-press': (13, 95),
  'band-pull-apart': (19, 94),
  'band-row': (33, 76),
  'band-triceps-pushdown': (29, 90),
  'barbell-curl': (11, 95),
  'barbell-row': (16, 90),
  'barbell-skull-crusher': (38, 84),
  'barbell-squat': (12, 76),
  'bench-dip': (28, 78),
  'bench-press': (21, 79),
  'bodyweight-lunge': (17, 79),
  'bodyweight-squat': (13, 90),
  'bulgarian-split-squat': (14, 85),
  'cable-crunch': (3, 77),
  'cable-curl': (12, 90),
  'cable-fly': (8, 89),
  'cable-kickback': (25, 84),
  'cable-lateral-raise': (25, 85),
  'cable-pull-through': (14, 83),
  'calf-raise': (3, 91),
  'chest-dip': (18, 93),
  'chin-up': (12, 96),
  'close-grip-bench-press': (21, 80),
  'concentration-curl': (15, 94),
  'crunch': (40, 70),
  'curtsy-lunge': (22, 92),
  'deadlift': (7, 86),
  'decline-bench-press': (28, 73),
  'deficit-deadlift': (8, 81),
  'diamond-push-up': (18, 83),
  'dumbbell-bench-press': (26, 82),
  'dumbbell-curl': (10, 98),
  'dumbbell-floor-press': (35, 72),
  'dumbbell-fly': (30, 85),
  'dumbbell-lunge': (17, 78),
  'dumbbell-pullover': (31, 75),
  'dumbbell-rdl': (10, 90),
  'dumbbell-row': (26, 80),
  'dumbbell-shoulder-press': (30, 92),
  'dumbbell-split-squat': (17, 84),
  'dumbbell-step-up': (6, 91),
  'face-pull': (20, 90),
  'front-raise': (25, 97),
  'front-squat': (19, 89),
  'glute-bridge': (43, 67),
  'goblet-squat': (15, 88),
  'hack-squat': (31, 82),
  'hammer-curl': (8, 98),
  'hanging-knee-raise': (13, 82),
  'hanging-leg-raise': (22, 92),
  'hip-thrust': (29, 72),
  'incline-bench-press': (22, 79),
  'incline-dumbbell-curl': (28, 85),
  'incline-dumbbell-press': (20, 78),
  'incline-push-up': (35, 78),
  'inverted-row': (33, 67),
  'kettlebell-deadlift': (14, 87),
  'kettlebell-sumo-squat': (11, 96),
  'kettlebell-swing': (17, 92),
  'lat-pulldown': (5, 95),
  'lateral-raise': (25, 98),
  'leg-extension': (18, 88),
  'leg-press': (27, 76),
  'lying-leg-curl': (31, 76),
  'machine-chest-press': (5, 92),
  'overhead-press': (5, 88),
  'overhead-triceps-extension': (5, 92),
  'pallof-press': (20, 93),
  'pause-squat': (11, 83),
  'pec-deck': (12, 92),
  'pendlay-row': (24, 82),
  'plank': (40, 62),
  'preacher-curl': (17, 97),
  'pull-up': (20, 92),
  'push-press': (10, 96),
  'push-up': (32, 63),
  'rack-pull': (13, 93),
  'rear-delt-fly': (28, 86),
  'reverse-crunch': (45, 72),
  'reverse-curl': (19, 98),
  'reverse-pec-deck': (8, 95),
  'romanian-deadlift': (12, 77),
  'rope-pushdown': (10, 96),
  'russian-twist': (24, 85),
  'seated-cable-row': (26, 82),
  'seated-leg-curl': (25, 82),
  'side-plank': (30, 70),
  'single-leg-hip-thrust': (20, 80),
  'single-leg-rdl': (28, 81),
  'sit-up': (40, 74),
  'skull-crusher': (38, 84),
  'smith-close-grip-bench-press': (21, 87),
  'smith-incline-press': (20, 92),
  'smith-lunge': (18, 83),
  'smith-machine-bench-press': (25, 90),
  'smith-machine-squat': (22, 93),
  'smith-romanian-deadlift': (18, 90),
  'smith-shoulder-press': (16, 98),
  'spider-curl': (25, 83),
  'straight-arm-pulldown': (8, 88),
  'sumo-deadlift': (18, 82),
  'suspension-biceps-curl': (5, 90),
  'trap-bar-deadlift': (11, 85),
  'upright-row': (23, 89),
  'z-press': (10, 90),
};

/// Where to draw a clip of [aspect] (width / height) in [box]: as wide as the box, with the movement
/// between [top] and [bottom] as far as it fits. Only a box much wider than a phone (a tablet) gets
/// a narrower clip, so the movement is never mostly hidden.
///
/// With [whole], the complete movement always fits, even if the clip gets narrower than the box.
Rect clipRect(String? slug, Size box, double aspect, {double top = 0, double bottom = 0, bool whole = false}) {
  final (from, to) = _clipSpan[slug] ?? (6, 94);
  final start = (from - 3).clamp(0, 100) / 100, end = (to + 3).clamp(0, 100) / 100;
  final room = math.max(box.height - top - bottom, box.height * 0.3);
  final height = math.min(box.width / aspect, (whole ? 1 : 2.2) * room / (end - start));
  final slack = math.max(0.0, room - height * (end - start));
  // The clip always reaches the top edge; a low movement slides up, away from the controls.
  // Only a [whole] clip may start lower, so raised hands stay clear of the notch.
  final wanted = top + slack / 2 - height * start;
  final y = whole ? wanted : math.min(0.0, wanted);
  return Rect.fromLTWH((box.width - height * aspect) / 2, y, height * aspect, height);
}

/// Draws [child] (a clip or its photo) at [clipRect]; it melts into the screen at the bottom.
class ClipFrame extends StatelessWidget {
  const ClipFrame(
      {super.key,
      required this.slug,
      required this.aspect,
      required this.child,
      this.top = 0,
      this.bottom = 0,
      this.whole = false});
  final String? slug;
  final double aspect, top, bottom;
  final bool whole;
  final Widget child;

  /// The room beside a whole clip, filled with the clip itself: mirrored at its edges, so the gym
  /// goes on without a seam, and out of focus, so the eye stays on the movement.
  Widget _sides(Rect r) => ExcludeSemantics(
        child: IgnorePointer(
          child: ImageFiltered(
            imageFilter: ImageFilter.blur(sigmaX: 16, sigmaY: 16, tileMode: TileMode.clamp),
            child: Stack(clipBehavior: Clip.hardEdge, children: [
              for (final i in const [-1, 0, 1])
                Positioned.fromRect(
                  rect: Rect.fromLTRB(r.left + i * r.width, math.min(0, r.top), r.right + i * r.width, r.bottom),
                  child: Transform.flip(flipX: i != 0, child: child),
                ),
            ]),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        final r = clipRect(slug, box.biggest, aspect, top: top, bottom: bottom, whole: whole);
        Widget fade(Widget child, Alignment begin, Alignment end, List<double> stops, List<int> alphas) => ShaderMask(
              blendMode: BlendMode.dstIn,
              shaderCallback: (b) => LinearGradient(
                begin: begin,
                end: end,
                stops: stops,
                colors: [for (final a in alphas) Color.fromARGB(a, 0, 0, 0)],
              ).createShader(b),
              child: child,
            );
        var clip = fade(child, Alignment.topCenter, Alignment.bottomCenter, const [0.88, 1], const [255, 0]);
        if (r.top > 0.5) {
          clip = fade(clip, Alignment.topCenter, Alignment.bottomCenter, const [0, 0.04], const [0, 255]);
        }
        if (r.left > 0.5) {
          clip = fade(clip, Alignment.centerLeft, Alignment.centerRight,
              whole ? const [0, .16, .84, 1] : const [0, .1, .9, 1], const [0, 255, 255, 0]);
        }
        final sides = whole && r.left > 0.5;
        return Stack(clipBehavior: Clip.hardEdge, children: [
          if (sides)
            Positioned.fill(
                child: fade(_sides(r), Alignment.topCenter, Alignment.bottomCenter, const [0.8, 1], const [255, 0])),
          Positioned.fromRect(rect: r, child: clip),
        ]);
      });
}
