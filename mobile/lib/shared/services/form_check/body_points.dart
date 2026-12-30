import 'dart:ui' show Offset, Size;

import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';

import 'pose_analyzer.dart';

/// Where the joints are in one camera image, from 0 to 1 across and down the upright picture the
/// user sees. Drawn over the live camera and then dropped: never stored or sent (Constitution II).
class BodyPoints {
  const BodyPoints(this.at);
  final Map<PoseLandmarkType, Offset> at;

  static const _left = [
    PoseLandmarkType.leftEar,
    PoseLandmarkType.leftShoulder,
    PoseLandmarkType.leftElbow,
    PoseLandmarkType.leftWrist,
    PoseLandmarkType.leftHip,
    PoseLandmarkType.leftKnee,
    PoseLandmarkType.leftAnkle,
    PoseLandmarkType.leftFootIndex,
  ];
  static const _right = [
    PoseLandmarkType.rightEar,
    PoseLandmarkType.rightShoulder,
    PoseLandmarkType.rightElbow,
    PoseLandmarkType.rightWrist,
    PoseLandmarkType.rightHip,
    PoseLandmarkType.rightKnee,
    PoseLandmarkType.rightAnkle,
    PoseLandmarkType.rightFootIndex,
  ];

  /// The joints of [pose] seen in an [image] of the camera turned by [rotation] degrees.
  ///
  /// iOS hands over upright pictures, already mirrored for the front camera. Android hands over the
  /// sensor's own picture: ML Kit turns the points, and the front camera's are mirrored here.
  factory BodyPoints.of(Pose pose, Size image, {required int rotation, required bool ios}) {
    final turned = !ios && rotation % 180 == 90;
    final width = turned ? image.height : image.width, height = turned ? image.width : image.height;
    final mirror = !ios && rotation == 270;
    return BodyPoints({
      for (final p in pose.landmarks.values)
        if (p.likelihood >= PoseAnalyzer.minLandmarkLikelihood)
          p.type: Offset(mirror ? 1 - p.x / width : p.x / width, p.y / height),
    });
  }

  /// Halfway to [next], so the drawing does not shake.
  BodyPoints towards(BodyPoints next) => BodyPoints({
        for (final MapEntry(:key, :value) in next.at.entries)
          key: at[key] == null ? value : Offset.lerp(at[key], value, .6)!,
      });

  /// The lines to draw. Side-on only the nearer side of the body, else both sides and the lines
  /// between the shoulders and the hips.
  List<List<PoseLandmarkType>> lines(BodyView view) {
    int seen(List<PoseLandmarkType> side) => side.where(at.containsKey).length;
    final sides = switch (view) {
      BodyView.front => [_left, _right],
      BodyView.side => [seen(_left) >= seen(_right) ? _left : _right],
    };
    return [
      for (final s in sides) ...[
        [s[0], s[1], s[4], s[5], s[6], s[7]],
        [s[1], s[2], s[3]],
      ],
      if (view == BodyView.front) ...[
        [_left[1], _right[1]],
        [_left[4], _right[4]],
      ],
    ];
  }

  /// The joints [liftKey] is judged by.
  static Set<PoseLandmarkType> keyJoints(String liftKey) => switch (PoseAnalyzer.repAngleKey(liftKey)) {
        'knee_angle' => const {PoseLandmarkType.leftKnee, PoseLandmarkType.rightKnee},
        'hip_angle' => const {PoseLandmarkType.leftHip, PoseLandmarkType.rightHip},
        _ => const {PoseLandmarkType.leftElbow, PoseLandmarkType.rightElbow},
      };
}
