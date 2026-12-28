// T259 — a squat is counted and judged the same way from wherever the phone stands (FR-022/023).
// A simple 3D body is projected through a phone camera on the floor, so these tests see the same
// foreshortening the real camera does.
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';
import 'package:tekto/shared/services/form_check/form_check_pipeline.dart';
import 'package:tekto/shared/services/form_check/pose_analyzer.dart';

const _rad = math.pi / 180;

/// [depth] 0 = standing, 1 = thighs level with the floor. [turn] 0 = facing the camera, 90 = side-on.
/// [cave] moves both knees inward, in metres. [distance] is camera to feet.
Pose _squatter(double depth,
    {double turn = 0, double cave = 0, double distance = 2.2, double noise = 0, math.Random? random}) {
  final shin = 30 * depth * _rad, thigh = 90 * depth * _rad, torso = 40 * depth * _rad;
  final kneeUp = .08 + .42 * math.cos(shin), kneeFwd = .42 * math.sin(shin);
  final hipUp = kneeUp + .42 * math.cos(thigh), hipFwd = kneeFwd - .42 * math.sin(thigh);
  final shoulderUp = hipUp + .5 * math.cos(torso), shoulderFwd = hipFwd + .5 * math.sin(torso);
  final kneeSide = .135 + .065 * depth - cave;

  final landmarks = <PoseLandmarkType, PoseLandmark>{};
  void add(PoseLandmarkType t, double side, double up, double fwd) {
    final a = turn * _rad;
    final x = side * math.cos(a) + fwd * math.sin(a);
    final z = distance - (fwd * math.cos(a) - side * math.sin(a)); // away from the camera
    const cameraUp = .15, tilt = 14 * _rad; // on the floor, leaning back
    final y = up - cameraUp;
    final zc = z * math.cos(tilt) + y * math.sin(tilt), yc = y * math.cos(tilt) - z * math.sin(tilt);
    double jitter() => random == null ? 0 : (random.nextDouble() * 2 - 1) * noise;
    landmarks[t] = PoseLandmark(
        type: t, x: 240 + 520 * x / zc + jitter(), y: 320 - 520 * yc / zc + jitter(), z: 0, likelihood: .95);
  }

  add(PoseLandmarkType.leftAnkle, .17, .08, 0);
  add(PoseLandmarkType.rightAnkle, -.17, .08, 0);
  add(PoseLandmarkType.leftKnee, kneeSide, kneeUp, kneeFwd);
  add(PoseLandmarkType.rightKnee, -kneeSide, kneeUp, kneeFwd);
  add(PoseLandmarkType.leftHip, .1, hipUp, hipFwd);
  add(PoseLandmarkType.rightHip, -.1, hipUp, hipFwd);
  add(PoseLandmarkType.leftShoulder, .18, shoulderUp, shoulderFwd);
  add(PoseLandmarkType.rightShoulder, -.18, shoulderUp, shoulderFwd);
  return Pose(landmarks: landmarks);
}

/// Depth over one rep: down and up in 30 frames, about two seconds.
List<double> _rep([double deepest = 1]) =>
    [for (var i = 0; i <= 30; i++) deepest * (1 - math.cos(2 * math.pi * i / 30)) / 2];

void main() {
  const analyzer = PoseAnalyzer();

  for (final turn in [0.0, 30.0, 45.0, 90.0]) {
    test('5 squats seen from $turn° are 5 clean reps, also when just short of level', () {
      for (final deepest in [.9, 1.0]) {
        final random = math.Random(1);
        final pipeline = FormCheckPipeline.live(liftKey: 'squat');
        for (final d in [...List.filled(15, 0.0), for (var r = 0; r < 5; r++) ..._rep(deepest)]) {
          pipeline.add(analyzer.analyze(_squatter(d, turn: turn, noise: 2, random: random), 'squat'));
        }
        final s = pipeline.finish(language: 'en');
        expect(s.repCount, 5);
        expect(s.flaggedReps, isEmpty);
        expect(s.cuesShown, isEmpty);
      }
    });
  }

  test('half squats facing the camera are not counted and ask for more depth', () {
    final pipeline = FormCheckPipeline.live(liftKey: 'squat');
    for (final d in [...List.filled(15, 0.0), ..._rep(.5), ..._rep(.5)]) {
      pipeline.add(analyzer.analyze(_squatter(d), 'squat'));
    }
    final s = pipeline.finish(language: 'en');
    expect(s.repCount, 0);
    expect(s.cuesShown, ['depth_too_shallow']);
  });

  test('knees caving in on reps 2 and 4 flags those reps only', () {
    final pipeline = FormCheckPipeline.live(liftKey: 'squat');
    void feed(double d, {double cave = 0}) => pipeline.add(analyzer.analyze(_squatter(d, cave: cave), 'squat'));
    for (var i = 0; i < 15; i++) {
      feed(0);
    }
    for (var r = 1; r <= 5; r++) {
      for (final d in _rep()) {
        feed(d, cave: r.isEven ? .13 * d : 0);
      }
    }
    final s = pipeline.finish(language: 'en');
    expect(s.repCount, 5);
    expect(s.flaggedReps, [2, 4]);
  });

  test('knees are not judged from the side', () {
    final r = analyzer.analyze(_squatter(1, turn: 90, cave: .13), 'squat');
    expect(r.activeCues, isEmpty);
  });

  test('the rep counts on the way up, before the legs are fully straight', () {
    final pipeline = FormCheckPipeline.live(liftKey: 'squat');
    for (final d in [...List.filled(15, 0.0), ..._rep().take(16)]) {
      pipeline.add(analyzer.analyze(_squatter(d), 'squat'));
    }
    var last = 0.0;
    for (final d in _rep().skip(16)) {
      last = d;
      if (pipeline.add(analyzer.analyze(_squatter(d), 'squat')).repCompleted) break;
    }
    expect(pipeline.repCount, 1);
    expect(last, greaterThan(.15)); // still clearly bent
  });

  test('nothing counts until the user has stood still in view', () {
    final pipeline = FormCheckPipeline.live(liftKey: 'squat');
    // Getting up from the phone, then walking back.
    for (final d in [1.0, 1.0, .8, .5, .2, 0.0, 0.0]) {
      final o = pipeline.add(analyzer.analyze(_squatter(d), 'squat'));
      expect(o.hint, PositionHint.standStill);
    }
    expect(pipeline.repCount, 0);
    late FrameOutcome o;
    for (var i = 0; i < 15; i++) {
      o = pipeline.add(analyzer.analyze(_squatter(0), 'squat'));
    }
    expect(o.hint, isNull);
  });

  test('side-on squatter is asked to face the camera, facing deadlifter to turn', () {
    PositionHint? hint(String lift, double turn) {
      final pipeline = FormCheckPipeline.live(liftKey: lift);
      late FrameOutcome o;
      for (var i = 0; i < 30; i++) {
        o = pipeline.add(analyzer.analyze(_squatter(0, turn: turn), lift));
      }
      return o.hint;
    }

    expect(hint('squat', 90), PositionHint.faceCamera);
    expect(hint('squat', 0), isNull);
    expect(hint('deadlift', 0), PositionHint.turnSideOn);
    expect(hint('deadlift', 90), isNull);
  });

  test('nobody in view: says so after a moment, and keeps the count', () {
    final pipeline = FormCheckPipeline.live(liftKey: 'squat');
    expect(pipeline.addNobody().hint, isNot(PositionHint.notVisible));
    late FrameOutcome o;
    for (var i = 0; i < 15; i++) {
      o = pipeline.addNobody();
    }
    expect(o.hint, PositionHint.notVisible);
    expect(o.repCount, 0);
  });
}
