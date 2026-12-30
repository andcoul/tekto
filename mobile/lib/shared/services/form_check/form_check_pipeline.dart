import 'body_points.dart';
import 'cue_engine.dart';
import 'form_score_calculator.dart';
import 'pose_analyzer.dart';
import 'rep_counter.dart';

/// What the live screen shows after one frame.
class FrameOutcome {
  const FrameOutcome(
      {required this.cues,
      required this.repCount,
      required this.repCompleted,
      this.hint,
      this.deep = false,
      this.body});

  /// The same outcome with where the body is in the picture.
  FrameOutcome withBody(BodyPoints? body) =>
      FrameOutcome(cues: cues, repCount: repCount, repCompleted: repCompleted, hint: hint, deep: deep, body: body);

  /// Squat or lunge: low enough for the rep to count.
  final bool deep;

  /// Where the joints are, to draw them over the camera.
  final BodyPoints? body;

  /// What the user should change for the check to be accurate; null when all is well.
  final PositionHint? hint;

  /// At most 3, highest severity first; only "adjust lighting" when confidence is low.
  final List<FormCue> cues;
  final int repCount;
  final bool repCompleted;
}

/// Where to stand, shown over the live camera.
enum PositionHint { standStill, notVisible, faceCamera, turnSideOn }

/// Camera-free half of a form-check set: counts reps, tags each frame with its rep, adds
/// rep-level cues and times frame processing. [FormCheckService] feeds it from ML Kit.
///
/// Holds only angles and cue keys, never image data (Principle II).
class FormCheckPipeline {
  FormCheckPipeline({
    required this.liftKey,
    CueEngine cueEngine = const CueEngine(),
    this.readyFrames = 0,
    this.faultFrames = 1,
  })  : _counter = RepCounter(liftKey: liftKey),
        _angleKey = PoseAnalyzer.repAngleKey(liftKey)!,
        _topCheck = PoseAnalyzer.topOfRepCheck(liftKey),
        _cueEngine = cueEngine;

  /// For the camera: squats and lunges count once the user has stood still in view, so walking
  /// back from the phone is not a rep, and a fault must last a few frames to be shown.
  FormCheckPipeline.live({required String liftKey, CueEngine cueEngine = const CueEngine()})
      : this(
          liftKey: liftKey,
          cueEngine: cueEngine,
          readyFrames: _depthLifts.contains(liftKey) ? 8 : 0,
          faultFrames: 3,
        );

  final String liftKey;

  /// Frames in a row standing in view before counting starts.
  final int readyFrames;

  /// Frames in a row a fault must be seen on.
  final int faultFrames;

  /// Frames in a row before a position hint shows, so it does not flicker.
  static const hintFrames = 10;

  int _standing = 0, _wrongView = 0, _notVisible = 0;
  final _faultStreak = <String, int>{};
  final RepCounter _counter;
  final String _angleKey;
  final TopOfRepCheck? _topCheck;
  final CueEngine _cueEngine;
  final _frames = <FormFrameResult>[];
  final _processingMs = <int>[];

  /// Lifts where turning back up before full depth means "go deeper".
  static const _depthLifts = {'squat', 'lunge'};

  /// A press must rise this far above the bottom threshold before its top is judged, so
  /// jitter at the bottom is never read as a short press.
  static const minAscentDegrees = 30.0;

  // Top-of-rep tracking (T129): from full depth up to the point where the angle turns down.
  bool _ascending = false;
  double _peak = 0;
  bool _countedThisAscent = false;

  int get repCount => _counter.repCount;

  /// Median per-frame processing time so far; null before the first timed frame.
  double? get medianProcessingMs => _processingMs.isEmpty ? null : medianOf(_processingMs);

  bool get _ready => _standing >= readyFrames;

  /// A camera frame with nobody in it.
  FrameOutcome addNobody() {
    _notVisible++;
    if (!_ready) _standing = 0;
    return FrameOutcome(cues: const [], repCount: repCount, repCompleted: false, hint: _hint());
  }

  PositionHint? _hint() {
    if (_notVisible >= hintFrames) return PositionHint.notVisible;
    if (_wrongView >= hintFrames) {
      return PoseAnalyzer.viewFor(liftKey) == BodyView.front ? PositionHint.faceCamera : PositionHint.turnSideOn;
    }
    return _ready ? null : PositionHint.standStill;
  }

  /// Adds one analysed frame. [processing] is the time from camera frame to result.
  FrameOutcome add(FormFrameResult frame, {Duration? processing}) {
    if (processing != null) _processingMs.add(processing.inMilliseconds);

    final angle = frame.jointAngleSnapshot[_angleKey];
    final visible = _cueEngine.isConfident(frame);
    _notVisible = visible ? 0 : _notVisible + 1;
    _wrongView = visible && frame.view != null && frame.view != PoseAnalyzer.viewFor(liftKey) ? _wrongView + 1 : 0;

    if (!_ready) {
      final standing = visible && angle != null && angle >= _counter.thresholds.topThreshold;
      _standing = standing ? _standing + 1 : 0;
      return FrameOutcome(cues: const [], repCount: 0, repCompleted: false, hint: _hint());
    }

    final noRepsBefore = _counter.noRepCount;
    final completed = angle != null && _counter.update(angle);

    _faultStreak.removeWhere((key, _) => !frame.activeCues.contains(key));
    for (final key in frame.activeCues) {
      _faultStreak[key] = (_faultStreak[key] ?? 0) + 1;
    }
    final cues = [
      for (final key in frame.activeCues)
        if (_faultStreak[key]! >= faultFrames) key
    ];
    if (_counter.noRepCount > noRepsBefore && _depthLifts.contains(liftKey)) cues.add('depth_too_shallow');

    // The frame that finishes a rep belongs to it; frames mid-rep to the next one.
    var repIndex = completed ? _counter.repCount : (_counter.inRep ? _counter.repCount + 1 : 0);

    final topFault = angle == null ? null : _judgeTop(angle, completed);
    if (topFault != null) {
      cues.add(topFault.cueKey);
      // A counted rep that stopped short is flagged; a press too short to count is not a rep.
      repIndex = topFault.counted ? _counter.repCount : 0;
    }

    final tagged = frame.copyWith(activeCues: cues, repDetected: completed, repIndex: repIndex);
    _frames.add(tagged);

    return FrameOutcome(
        cues: _cueEngine.evaluate(tagged),
        repCount: _counter.repCount,
        repCompleted: completed,
        hint: _hint(),
        deep:
            visible && angle != null && _depthLifts.contains(liftKey) && angle <= _counter.thresholds.bottomThreshold);
  }

  /// Follows each press from full depth to the frame where it turns back down, then judges
  /// its highest angle against [TopOfRepCheck.minDegrees]. Returns the fault on that frame.
  ({String cueKey, bool counted})? _judgeTop(double angle, bool completed) {
    final check = _topCheck;
    if (check == null) return null;

    if (!_ascending) {
      if (!_counter.atBottom) return null;
      _ascending = true;
      _peak = angle;
      _countedThisAscent = false;
      return null;
    }

    if (completed) _countedThisAscent = true;
    if (angle > _peak) {
      _peak = angle;
      return null;
    }
    if (angle > _peak - RepCounter.reversalMargin) return null;

    // Turned back down: this was the top of the press.
    _ascending = false;
    final rose = _peak - _counter.thresholds.bottomThreshold >= minAscentDegrees;
    if (!rose || _peak >= check.minDegrees) return null;
    return (cueKey: check.cueKey, counted: _countedThisAscent);
  }

  /// Post-set summary (FR-024).
  FormSetSummary finish({required String language}) => FormScoreCalculator(cueEngine: _cueEngine).calculate(
        frames: List.unmodifiable(_frames),
        liftKey: liftKey,
        language: language,
        repCount: _counter.repCount,
      );
}

double medianOf(List<int> values) {
  final sorted = [...values]..sort();
  final mid = sorted.length ~/ 2;
  return sorted.length.isOdd ? sorted[mid].toDouble() : (sorted[mid - 1] + sorted[mid]) / 2;
}
