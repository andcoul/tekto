import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../../core/l10n/gen/app_localizations.dart';
import '../../core/theme/app_theme.dart';
import 'clip_caption.dart';
import 'photo_focus.dart';
import 'tek.dart';

enum VideoSourceKind { local, remote, proRequired, unavailable }

class VideoSource {
  const VideoSource(this.kind, [this.location]);
  final VideoSourceKind kind;

  /// File path for [VideoSourceKind.local], URL for [VideoSourceKind.remote].
  final String? location;
}

/// Picks what to play (Constitution I v2.0.0: offline video is a Pro entitlement).
///
/// - Pro + downloaded file → local file (online or offline).
/// - Online → stream, for everyone (a file left over from a past Pro period is not used).
/// - Offline, not Pro → inline "offline video requires Pro" notice.
/// - Otherwise (Pro offline without a download, or no URL) → unavailable.
VideoSource resolveVideoSource({
  required bool isPro,
  required bool isOnline,
  required String? localPath,
  required String? remoteUrl,
}) {
  if (isPro && localPath != null) return VideoSource(VideoSourceKind.local, localPath);
  if (isOnline && remoteUrl != null) return VideoSource(VideoSourceKind.remote, remoteUrl);
  if (!isOnline && !isPro) return const VideoSource(VideoSourceKind.proRequired);
  return const VideoSource(VideoSourceKind.unavailable);
}

/// Caption track for [language] from the same source as the video, falling back to English.
String? captionSourceFor(
  VideoSourceKind kind,
  String language, {
  required Map<String, String> remote,
  required Map<String, String> local,
}) {
  final tracks = switch (kind) {
    VideoSourceKind.local => local,
    VideoSourceKind.remote => remote,
    _ => const <String, String>{},
  };
  return tracks[language] ?? tracks['en'];
}

/// Looping exercise video with WebVTT captions (FR-014, FR-035), as wide as the screen and melting
/// into it at the bottom. It fills its parent unless [height] is set.
///
/// The exercise photo ([posterSlug]) shows until the video plays, and behind any notice, so the
/// area is never blank. A tap pauses and resumes. Captions are on by default (Flutter exposes no
/// OS caption preference); the CC button turns them off.
class VideoPlayerWidget extends StatefulWidget {
  const VideoPlayerWidget({
    super.key,
    required this.isPro,
    required this.isOnline,
    this.localPath,
    this.remoteUrl,
    this.remoteCaptions = const {},
    this.localCaptions = const {},
    this.posterSlug,
    this.height,
    this.showCaptions = true,
    this.topInset = 0,
    this.bottomInset = 0,
    this.whole = false,
    this.onExpand,
    this.expandBottom,
  });

  final bool isPro;
  final bool isOnline;
  final String? localPath;
  final String? remoteUrl;

  /// Caption URLs keyed by language code ('en', 'fr').
  final Map<String, String> remoteCaptions;

  /// Downloaded caption file paths keyed by language code.
  final Map<String, String> localCaptions;
  final String? posterSlug;
  final double? height;

  /// False while other controls cover the clip.
  final bool showCaptions;

  /// Space kept clear for bars drawn over the top and controls over the bottom.
  final double topInset, bottomInset;

  /// Always shows the complete movement, for a short player. No captions: the page lists the same
  /// cues below, and the full-screen clip has them.
  final bool whole;

  /// Opens the clip full screen; adds the button for it.
  final VoidCallback? onExpand;

  /// Puts that button on the right, this far from the lower edge.
  final double? expandBottom;

  @override
  State<VideoPlayerWidget> createState() => VideoPlayerWidgetState();
}

class VideoPlayerWidgetState extends State<VideoPlayerWidget> {
  VideoPlayerController? _controller;
  bool _ready = false;
  bool _error = false;
  bool _captions = true;
  bool _hasCaptions = false;
  String? _initializedFor;

  VideoSource get _source => resolveVideoSource(
        isPro: widget.isPro,
        isOnline: widget.isOnline,
        localPath: widget.localPath,
        remoteUrl: widget.remoteUrl,
      );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _initializeIfNeeded();
  }

  @override
  void didUpdateWidget(VideoPlayerWidget old) {
    super.didUpdateWidget(old);
    _initializeIfNeeded();
  }

  void _initializeIfNeeded() {
    final source = _source;
    final language = Localizations.localeOf(context).languageCode;
    final key = '${source.kind}|${source.location}|$language';
    if (key == _initializedFor) return;
    _initializedFor = key;
    _disposePlayer();
    if (source.kind == VideoSourceKind.local || source.kind == VideoSourceKind.remote) {
      _initialize(source, language);
    }
  }

  Future<void> _initialize(VideoSource source, String language) async {
    // Reduce Motion: the first frame shows and a tap plays it.
    final still = MediaQuery.disableAnimationsOf(context);
    try {
      final controller = source.kind == VideoSourceKind.local
          ? VideoPlayerController.file(File(source.location!))
          : VideoPlayerController.networkUrl(Uri.parse(source.location!));
      _controller = controller;
      await controller.initialize();
      await controller.setVolume(0);
      await controller.setLooping(true);
      if (!still) await controller.play();
      if (!mounted || _controller != controller) return;
      setState(() => _ready = true);

      final location =
          captionSourceFor(source.kind, language, remote: widget.remoteCaptions, local: widget.localCaptions);
      if (location == null) return;
      final captions = await _loadCaptions(source.kind, location);
      if (captions == null || !mounted || _controller != controller) return;
      await controller.setClosedCaptionFile(Future.value(captions));
      if (mounted) setState(() => _hasCaptions = true);
    } on Object {
      // Any player failure (including platform Errors) shows the error state; it never
      // breaks the workout (Constitution I).
      if (mounted) setState(() => _error = true);
    }
  }

  /// Loads a WebVTT track; a missing or unreadable track never blocks the video.
  static Future<ClosedCaptionFile?> _loadCaptions(VideoSourceKind kind, String location) async {
    try {
      final contents = kind == VideoSourceKind.local
          ? await File(location).readAsString()
          : (await Dio().get<String>(location, options: Options(responseType: ResponseType.plain))).data ?? '';
      return WebVTTCaptionFile(contents);
    } on Object {
      return null;
    }
  }

  void _disposePlayer() {
    _controller?.dispose();
    _controller = null;
    _ready = false;
    _error = false;
    _hasCaptions = false;
  }

  @override
  void dispose() {
    _disposePlayer();
    super.dispose();
  }

  /// Pauses or resumes.
  void toggle() {
    final v = _controller;
    if (v == null) return;
    setState(() => v.value.isPlaying ? v.pause() : v.play());
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final notice = switch (_source.kind) {
      VideoSourceKind.proRequired => l.libraryOfflineProRequired,
      VideoSourceKind.unavailable => l.libraryVideoUnavailable,
      _ when _error => l.libraryVideoUnavailable,
      _ => null,
    };
    final v = _controller;
    final playing = _ready && v != null && notice == null;

    final captions = widget.showCaptions && _captions && !widget.whole;
    return ClipRect(
      child: SizedBox(
        height: widget.height,
        width: double.infinity,
        child: DecoratedBox(
          // The gym's own dark, so a narrow clip has no visible edge.
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              stops: [0.8, 1],
              colors: [Color(0xFF0C1013), heroDark],
            ),
          ),
          child: Stack(fit: StackFit.expand, children: [
            if (playing)
              Semantics(
                button: true,
                label: v.value.isPlaying ? l.videoPause : l.videoPlay,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: toggle,
                  child: ClipFrame(
                    slug: widget.posterSlug,
                    aspect: v.value.aspectRatio,
                    whole: widget.whole,
                    top: widget.topInset,
                    // The caption gets its own strip, so it does not cover the movement.
                    bottom: widget.bottomInset + (_hasCaptions && captions ? 58 : 0),
                    child: CoolGrey(child: VideoPlayer(v)),
                  ),
                ),
              )
            else if (widget.posterSlug case final slug?)
              ClipFrame(
                slug: null,
                aspect: 3 / 4,
                whole: widget.whole,
                top: widget.whole ? widget.topInset : 0,
                child: FocusPhoto(ExercisePhoto.asset(slug), fallback: (_) => const SizedBox()),
              ),
            if (playing && !v.value.isPlaying)
              const IgnorePointer(
                child: Center(child: TekIcon(TekIcons.playCircleFill, size: 56, color: Colors.white)),
              ),
            Positioned(
              // Clear of the captions button.
              left: notice == null ? 40 : 0,
              right: notice == null ? 40 : 0,
              // Under the top bar while other controls cover the lower part.
              top: widget.showCaptions ? null : widget.topInset - 14,
              bottom: widget.showCaptions ? widget.bottomInset - (notice == null ? 16 : 0) : null,
              child: IgnorePointer(
                child: Center(
                  child: notice != null
                      ? ClipCaption(text: notice)
                      : playing && captions
                          ? ValueListenableBuilder<VideoPlayerValue>(
                              valueListenable: v, builder: (_, value, __) => ClipCaption(text: value.caption.text))
                          : const SizedBox.shrink(),
                ),
              ),
            ),
            if (widget.onExpand != null && notice == null)
              Positioned(
                bottom: widget.expandBottom ?? widget.bottomInset + 6,
                left: widget.expandBottom == null ? 8 : null,
                right: widget.expandBottom == null ? null : 16,
                child: RoundButton(
                  icon: TekIcons.arrowUpLeftArrowDownRight,
                  label: l.workoutVideoFull,
                  onPhoto: true,
                  onPressed: () {
                    v?.pause();
                    widget.onExpand!();
                  },
                ),
              ),
            if (playing && _hasCaptions && widget.showCaptions && !widget.whole)
              Positioned(
                bottom: widget.bottomInset + 6,
                right: 8,
                child: RoundButton(
                  icon: _captions ? TekIcons.captionsBubbleFill : TekIcons.captionsBubble,
                  label: _captions ? l.videoCaptionsOff : l.videoCaptionsOn,
                  onPhoto: true,
                  onPressed: () => setState(() => _captions = !_captions),
                ),
              ),
          ]),
        ),
      ),
    );
  }
}
