import 'dart:math' as math;

import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';

// ---------------------------------------------------------------------------
// Output types
// ---------------------------------------------------------------------------

class FormFrameResult {
  const FormFrameResult({
    required this.activeCues,
    required this.repDetected,
    required this.jointAngleSnapshot,
    required this.confidence,
    this.repIndex = 0,
    this.view,
  });

  final List<String> activeCues; // cue keys, e.g. 'knee_cave', 'back_rounding'

  /// True on the frame where [RepCounter] completed a rep.
  final bool repDetected;
  final Map<String, double> jointAngleSnapshot; // angle name → degrees (or a normalized ratio)
  final double confidence;

  /// 1-based rep this frame belongs to; 0 when standing between reps (FR-024 flagged reps).
  final int repIndex;

  /// How the body is turned; null when it is in between or cannot be told.
  final BodyView? view;

  FormFrameResult copyWith({List<String>? activeCues, bool? repDetected, int? repIndex}) => FormFrameResult(
        activeCues: activeCues ?? this.activeCues,
        repDetected: repDetected ?? this.repDetected,
        jointAngleSnapshot: jointAngleSnapshot,
        confidence: confidence,
        repIndex: repIndex ?? this.repIndex,
        view: view,
      );
}

/// How the user is turned towards the camera.
enum BodyView { front, side }

// ---------------------------------------------------------------------------
// PoseAnalyzer
// ---------------------------------------------------------------------------

/// Turns one ML Kit [Pose] into joint angles and per-frame technique violations for a launch
/// lift. Rep counting and rep-level checks (depth, lockout) live in [FormCheckPipeline].
///
/// Geometry is 2D image coordinates (y grows downward). Distances are divided by a body
/// segment length so thresholds do not depend on camera resolution or distance.
/// Thresholds are first estimates and are tuned on device (quickstart Scenario 4).
///
/// Principle II: frames are never stored or transmitted; only the numbers below are kept.
class PoseAnalyzer {
  const PoseAnalyzer();

  /// Landmarks below this likelihood are treated as not visible.
  static const minLandmarkLikelihood = 0.5;

  /// Knee drifting toward the midline by more than this share of leg length.
  static const kneeCaveRatio = 0.08;

  /// Hips below the shoulder–ankle line by more than this share of body length.
  static const hipSagRatio = 0.06;

  /// Upper arm more than this many degrees away from the torso at the bottom of a press.
  static const elbowFlareDegrees = 75.0;

  /// Head and upper back folding forward from the hip–shoulder line by more than this.
  static const backRoundingDegrees = 40.0;

  /// Overhead press: elbow angle a press must reach at the top to count as locked out.
  static const lockoutElbowDegrees = 165.0;

  /// Hip thrust: hip angle a thrust must reach at the top to count as full extension.
  static const hipExtensionDegrees = 170.0;

  /// Hips at least this wide, as a share of shin length: the knees can be judged.
  static const kneeViewRatio = 0.3;

  /// A lunge judges one knee, so the user must face the camera more squarely than for a squat,
  /// where the two knees even out a small turn.
  static const lungeKneeViewRatio = 0.42;

  /// How to stand for [liftKey]: facing the camera shows the knees, side-on shows the back,
  /// hips and elbows.
  static BodyView viewFor(String liftKey) => liftKey == 'squat' || liftKey == 'lunge' ? BodyView.front : BodyView.side;

  /// The angle [RepCounter] counts for [liftKey]; null when the lift is not supported.
  static String? repAngleKey(String liftKey) => switch (liftKey) {
        'squat' || 'lunge' => 'knee_angle',
        'deadlift' || 'hip_thrust' => 'hip_angle',
        'bench_press' || 'overhead_press' || 'row' || 'push_up' => 'elbow_angle',
        _ => null,
      };

  /// Faults that only show at the top of a rep (FR-022 live cue for these lifts). A single
  /// frame cannot tell "still pressing" from "stopped short", so [FormCheckPipeline] judges
  /// the highest angle of each press when it turns back down.
  static TopOfRepCheck? topOfRepCheck(String liftKey) => switch (liftKey) {
        'overhead_press' =>
          const TopOfRepCheck(angleKey: 'elbow_angle', minDegrees: lockoutElbowDegrees, cueKey: 'incomplete_lockout'),
        'hip_thrust' => const TopOfRepCheck(
            angleKey: 'hip_angle', minDegrees: hipExtensionDegrees, cueKey: 'incomplete_hip_extension'),
        _ => null,
      };

  FormFrameResult analyze(Pose pose, String liftKey) {
    final p = _PoseView(pose);
    final angles = <String, double>{};
    final cues = <String>[];

    switch (liftKey) {
      case 'squat':
      case 'lunge':
        final knee = p.kneeBend();
        if (knee != null) angles['knee_angle'] = knee;
        // Side-on, the camera cannot see the knees move in or out.
        final width = p.hipWidth();
        final cave = width != null && width >= (liftKey == 'lunge' ? lungeKneeViewRatio : kneeViewRatio)
            ? p.kneeCave(frontLegOnly: liftKey == 'lunge')
            : null;
        if (cave != null) {
          angles['knee_cave'] = cave;
          // Only under load: standing knees are not judged.
          if (cave > kneeCaveRatio && (knee ?? 180) < 150) cues.add('knee_cave');
        }
      case 'deadlift':
      case 'row':
        final hip = p.bestAngle(_hipJoints);
        if (hip != null) angles['hip_angle'] = hip;
        if (liftKey == 'row') {
          final elbow = p.bestAngle(_elbowJoints);
          if (elbow != null) angles['elbow_angle'] = elbow;
        }
        final rounding = p.backRounding();
        if (rounding != null) {
          angles['back_rounding'] = rounding;
          if (rounding > backRoundingDegrees && (hip ?? 180) < 150) cues.add('back_rounding');
        }
      case 'hip_thrust':
        final hip = p.bestAngle(_hipJoints);
        if (hip != null) angles['hip_angle'] = hip;
      case 'bench_press':
      case 'overhead_press':
        final elbow = p.bestAngle(_elbowJoints);
        if (elbow != null) angles['elbow_angle'] = elbow;
        if (liftKey == 'bench_press') {
          final shoulder = p.bestAngle(_shoulderJoints);
          if (shoulder != null) {
            angles['shoulder_angle'] = shoulder;
            if (shoulder > elbowFlareDegrees && (elbow ?? 180) < 120) cues.add('elbow_flare');
          }
        }
      case 'push_up':
        final elbow = p.bestAngle(_elbowJoints);
        if (elbow != null) angles['elbow_angle'] = elbow;
        final sag = p.hipSag();
        if (sag != null) {
          angles['hip_sag'] = sag;
          if (sag > hipSagRatio) cues.add('hips_sagging');
        }
    }

    return FormFrameResult(
      activeCues: cues,
      repDetected: false,
      jointAngleSnapshot: angles,
      confidence: p.confidence(_landmarksFor(liftKey)),
      view: switch (liftKey) {
        'squat' || 'lunge' => p.legView(),
        'deadlift' || 'row' || 'overhead_press' => p.torsoView(),
        _ => null, // lying or in a plank: not judged
      },
    );
  }

  static List<PoseLandmarkType> _landmarksFor(String liftKey) => switch (liftKey) {
        'squat' || 'lunge' => _legs,
        'bench_press' || 'overhead_press' => _arms,
        _ => [..._arms, ..._legs],
      };
}

/// A rep-level check: the top of each rep must reach [minDegrees] on [angleKey], else [cueKey].
class TopOfRepCheck {
  const TopOfRepCheck({required this.angleKey, required this.minDegrees, required this.cueKey});

  final String angleKey;
  final double minDegrees;
  final String cueKey;
}

// ---------------------------------------------------------------------------
// Geometry over one pose
// ---------------------------------------------------------------------------

typedef _Joint = (PoseLandmarkType, PoseLandmarkType, PoseLandmarkType);

const _legJoints = [
  (PoseLandmarkType.leftHip, PoseLandmarkType.leftKnee, PoseLandmarkType.leftAnkle),
  (PoseLandmarkType.rightHip, PoseLandmarkType.rightKnee, PoseLandmarkType.rightAnkle),
];
const _hipJoints = [
  (PoseLandmarkType.leftShoulder, PoseLandmarkType.leftHip, PoseLandmarkType.leftKnee),
  (PoseLandmarkType.rightShoulder, PoseLandmarkType.rightHip, PoseLandmarkType.rightKnee),
];
const _elbowJoints = [
  (PoseLandmarkType.leftShoulder, PoseLandmarkType.leftElbow, PoseLandmarkType.leftWrist),
  (PoseLandmarkType.rightShoulder, PoseLandmarkType.rightElbow, PoseLandmarkType.rightWrist),
];
const _shoulderJoints = [
  (PoseLandmarkType.leftHip, PoseLandmarkType.leftShoulder, PoseLandmarkType.leftElbow),
  (PoseLandmarkType.rightHip, PoseLandmarkType.rightShoulder, PoseLandmarkType.rightElbow),
];
const _legs = [
  PoseLandmarkType.leftHip, PoseLandmarkType.rightHip, PoseLandmarkType.leftKnee, //
  PoseLandmarkType.rightKnee, PoseLandmarkType.leftAnkle, PoseLandmarkType.rightAnkle,
];
const _arms = [
  PoseLandmarkType.leftShoulder, PoseLandmarkType.rightShoulder, PoseLandmarkType.leftElbow, //
  PoseLandmarkType.rightElbow, PoseLandmarkType.leftWrist, PoseLandmarkType.rightWrist,
];

class _PoseView {
  _PoseView(this.pose);
  final Pose pose;

  PoseLandmark? _visible(PoseLandmarkType t) {
    final lm = pose.landmarks[t];
    return lm != null && lm.likelihood >= PoseAnalyzer.minLandmarkLikelihood ? lm : null;
  }

  /// Mean likelihood of the landmarks this lift depends on (missing ones count as 0).
  double confidence(List<PoseLandmarkType> types) {
    if (types.isEmpty) return 0;
    final sum = types.fold<double>(0, (acc, t) => acc + (pose.landmarks[t]?.likelihood ?? 0));
    return sum / types.length;
  }

  ({double angle, double likelihood})? _angle(_Joint j) {
    final a = _visible(j.$1), b = _visible(j.$2), c = _visible(j.$3);
    if (a == null || b == null || c == null) return null;
    return (angle: angleAt(a, b, c), likelihood: a.likelihood + b.likelihood + c.likelihood);
  }

  /// Angle on the side the camera sees best.
  double? bestAngle(List<_Joint> joints) {
    final found = joints.map(_angle).whereType<({double angle, double likelihood})>().toList();
    if (found.isEmpty) return null;
    found.sort((x, y) => y.likelihood.compareTo(x.likelihood));
    return found.first.angle;
  }

  /// Hip, knee and ankle of each leg the camera sees.
  Iterable<({PoseLandmark hip, PoseLandmark knee, PoseLandmark ankle})> get _legsSeen sync* {
    for (final j in _legJoints) {
      final h = _visible(j.$1), k = _visible(j.$2), a = _visible(j.$3);
      if (h != null && k != null && a != null) yield (hip: h, knee: k, ankle: a);
    }
  }

  /// The longest shin in view: a ruler that hardly changes with how the user is turned. In a
  /// lunge the back shin lies towards the camera, so the longer one is the front leg's.
  double? _shin() {
    final shins = _legsSeen.map((l) => _dist(l.knee, l.ankle)).where((d) => d > 0);
    return shins.isEmpty ? null : shins.reduce(math.max);
  }

  /// Knee bend in degrees, from how high the hip is above the knee: 180 standing, 90 with the
  /// hip level with the knee. Facing the camera, a bent knee points at the lens and its flat
  /// angle hardly changes; the height shows from every side. The more bent leg counts.
  double? kneeBend() {
    final shin = _shin();
    if (shin == null) return null;
    final rise = _legsSeen.map((l) => (l.knee.y - l.hip.y) / shin).reduce(math.min);
    return (90 + 90 * rise).clamp(0.0, 180.0);
  }

  /// Distance between the hips as a share of shin length: about 0.5 facing, 0 side-on.
  double? hipWidth() {
    final lh = _visible(PoseLandmarkType.leftHip), rh = _visible(PoseLandmarkType.rightHip), shin = _shin();
    return lh == null || rh == null || shin == null ? null : (lh.x - rh.x).abs() / shin;
  }

  BodyView? legView() => switch (hipWidth()) {
        null => null,
        >= PoseAnalyzer.kneeViewRatio => BodyView.front,
        < 0.2 => BodyView.side,
        _ => null,
      };

  /// From the shoulders' width as a share of the torso: about 0.7 facing, 0 side-on.
  BodyView? torsoView() {
    final ls = _visible(PoseLandmarkType.leftShoulder), rs = _visible(PoseLandmarkType.rightShoulder);
    final lh = _visible(PoseLandmarkType.leftHip), rh = _visible(PoseLandmarkType.rightHip);
    if (ls == null || rs == null || lh == null || rh == null) return null;
    final dx = (ls.x + rs.x - lh.x - rh.x) / 2, dy = (ls.y + rs.y - lh.y - rh.y) / 2;
    final torso = math.sqrt(dx * dx + dy * dy);
    if (torso == 0) return null;
    final ratio = (ls.x - rs.x).abs() / torso;
    return ratio > 0.5
        ? BodyView.front
        : ratio < 0.35
            ? BodyView.side
            : null;
  }

  /// Front view: how far the knees drift toward the midline from the hip–ankle line, as a
  /// share of leg length; negative means knees pushed out (good). The mean of both legs: when
  /// the user stands a little turned, both knees shift the same way in the image and it cancels
  /// out. In a lunge only the front leg is judged.
  double? kneeCave({bool frontLegOnly = false}) {
    final lh = _visible(PoseLandmarkType.leftHip), rh = _visible(PoseLandmarkType.rightHip);
    if (lh == null || rh == null) return null;
    final midX = (lh.x + rh.x) / 2;
    var legs = _legsSeen.toList();
    if (frontLegOnly && legs.length == 2) {
      legs.sort((a, b) => (a.knee.y - a.hip.y).compareTo(b.knee.y - b.hip.y));
      legs = [legs.first];
    }
    if (legs.length < (frontLegOnly ? 1 : 2)) return null;
    var total = 0.0;
    for (final (:hip, :knee, :ankle) in legs) {
      final legLength = _dist(hip, ankle);
      if (legLength == 0) return null;
      // x of the hip–ankle line at the knee's height. Deep in a squat the hip is as low as the
      // knee; the line is then read half way, where the knee of a straight leg would be.
      final t = (ankle.y - hip.y).abs() < 1e-6 ? 0.5 : ((knee.y - hip.y) / (ankle.y - hip.y)).clamp(0.5, 1.0);
      final lineX = hip.x + (ankle.x - hip.x) * t;
      final towardMidline = midX >= lineX ? 1 : -1;
      total += (knee.x - lineX) * towardMidline / legLength;
    }
    return total / legs.length;
  }

  /// Side view: hips below the shoulder–ankle line, as a share of body length.
  double? hipSag() {
    for (final side in [
      (PoseLandmarkType.leftShoulder, PoseLandmarkType.leftHip, PoseLandmarkType.leftAnkle),
      (PoseLandmarkType.rightShoulder, PoseLandmarkType.rightHip, PoseLandmarkType.rightAnkle),
    ]) {
      final s = _visible(side.$1), h = _visible(side.$2), a = _visible(side.$3);
      if (s == null || h == null || a == null) continue;
      final length = _dist(s, a);
      if (length == 0) continue;
      // Signed distance of the hip from the line; positive = below it (larger y) in image space.
      final cross = (a.x - s.x) * (h.y - s.y) - (a.y - s.y) * (h.x - s.x);
      final below = (a.x >= s.x ? cross : -cross) / length;
      return below / length;
    }
    return null;
  }

  /// Side view: angle between the hip→shoulder line and the shoulder→ear line. A neutral
  /// spine keeps them close to straight; folding the head and upper back forward bends it.
  /// 2D landmarks have no mid-spine point, so this is a proxy for upper-back rounding.
  double? backRounding() {
    for (final side in [
      (PoseLandmarkType.leftHip, PoseLandmarkType.leftShoulder, PoseLandmarkType.leftEar),
      (PoseLandmarkType.rightHip, PoseLandmarkType.rightShoulder, PoseLandmarkType.rightEar),
    ]) {
      final h = _visible(side.$1), s = _visible(side.$2), e = _visible(side.$3);
      if (h == null || s == null || e == null) continue;
      return 180 - angleAt(h, s, e);
    }
    return null;
  }
}

/// Angle ABC in degrees (0–180) at point [b].
double angleAt(PoseLandmark a, PoseLandmark b, PoseLandmark c) {
  final v1x = a.x - b.x, v1y = a.y - b.y, v2x = c.x - b.x, v2y = c.y - b.y;
  final m1 = math.sqrt(v1x * v1x + v1y * v1y), m2 = math.sqrt(v2x * v2x + v2y * v2y);
  if (m1 == 0 || m2 == 0) return 180;
  final cos = ((v1x * v2x + v1y * v2y) / (m1 * m2)).clamp(-1.0, 1.0);
  return math.acos(cos) * 180 / math.pi;
}

double _dist(PoseLandmark a, PoseLandmark b) => math.sqrt(math.pow(a.x - b.x, 2) + math.pow(a.y - b.y, 2));
