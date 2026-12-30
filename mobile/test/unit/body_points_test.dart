// T277 — where the joints are drawn over the camera, on both kinds of phone and both cameras.
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';
import 'package:tekto/features/form_check/ui/body_overlay.dart';
import 'package:tekto/shared/services/form_check/body_points.dart';
import 'package:tekto/shared/services/form_check/pose_analyzer.dart';

Pose _pose(Map<PoseLandmarkType, (double, double)> at, {double likelihood = .95}) => Pose(landmarks: {
      for (final e in at.entries)
        e.key: PoseLandmark(type: e.key, x: e.value.$1, y: e.value.$2, z: 0, likelihood: likelihood),
    });

void main() {
  const knee = PoseLandmarkType.leftKnee;

  test('iOS: the picture is upright and already mirrored, so points are used as they are', () {
    final b = BodyPoints.of(_pose({knee: (180, 960)}), const Size(720, 1280), rotation: 0, ios: true);
    expect(b.at[knee], const Offset(.25, .75));
  });

  test('Android: the sensor picture lies on its side; only the front camera is mirrored', () {
    // ML Kit gives points of the turned picture: 720 wide, 1280 high.
    final back = BodyPoints.of(_pose({knee: (180, 960)}), const Size(1280, 720), rotation: 90, ios: false);
    expect(back.at[knee], const Offset(.25, .75));
    final front = BodyPoints.of(_pose({knee: (180, 960)}), const Size(1280, 720), rotation: 270, ios: false);
    expect(front.at[knee], const Offset(.75, .75));
  });

  test('a joint the camera is not sure of is not drawn', () {
    final b = BodyPoints.of(_pose({knee: (1, 1)}, likelihood: .1), const Size(10, 10), rotation: 0, ios: true);
    expect(b.at, isEmpty);
  });

  test('side view draws the nearer side, front view both and the lines between them', () {
    final b = BodyPoints({
      for (final t in PoseLandmarkType.values)
        if (t.name.startsWith('right') || t == PoseLandmarkType.leftShoulder) t: const Offset(.5, .5),
    });
    final side = b.lines(BodyView.side);
    expect(side.expand((l) => l).every((t) => t.name.startsWith('right')), isTrue);
    expect(b.lines(BodyView.front), hasLength(6));
  });

  test('each lift is judged by its own joint', () {
    expect(BodyPoints.keyJoints('squat'), contains(PoseLandmarkType.leftKnee));
    expect(BodyPoints.keyJoints('deadlift'), contains(PoseLandmarkType.leftHip));
    expect(BodyPoints.keyJoints('bench_press'), contains(PoseLandmarkType.leftElbow));
  });

  test('the joints land on the picture, which fills the screen from its centre', () {
    const screen = Size(390, 844); // taller than the 3:4 picture, so the sides are cut
    expect(BodyOverlay.place(const Offset(.5, .5), screen, 4 / 3), const Offset(195, 422));
    final corner = BodyOverlay.place(Offset.zero, screen, 4 / 3);
    expect(corner.dy, closeTo(0, .01));
    expect(corner.dx, closeTo((390 - 633) / 2, .01));
  });
}
