import 'dart:async';

import 'package:flutter/widgets.dart';

import '../adapters/wrapped_video_adapter.dart';
import '../models/wrapped_media.dart';
import '../motion/motion_state.dart';
import 'wrapped_scope.dart';

/// A full-bleed image with slow Ken Burns pan and zoom and an optional
/// scrim, timed by the story's clock.
///
/// Image backgrounds use it; put it anywhere in a slide too, for example
/// as a framed photo. While the image loads, [loadingBuilder] (or nothing)
/// shows; if it fails, [errorBuilder] (or nothing).
class WrappedImage extends StatefulWidget {
  /// Creates an image.
  const WrappedImage({
    super.key,
    required this.image,
    this.fit = BoxFit.cover,
    this.kenBurns = const KenBurns(),
    this.scrim,
    this.loadingBuilder,
    this.errorBuilder,
    this.semanticLabel,
  });

  /// The image.
  final ImageProvider image;

  /// How the image fills the widget.
  final BoxFit fit;

  /// Pan and zoom. [KenBurns.none] for a still image.
  final KenBurns kenBurns;

  /// Painted over the image, or `null`.
  final Gradient? scrim;

  /// Shown while the image loads.
  final WidgetBuilder? loadingBuilder;

  /// Shown when the image cannot be loaded.
  final WidgetBuilder? errorBuilder;

  /// Read by screen readers. `null` hides the image from them.
  final String? semanticLabel;

  @override
  State<WrappedImage> createState() => _WrappedImageState();
}

class _WrappedImageState extends WrappedMotionState<WrappedImage> {
  Duration get _length =>
      widget.kenBurns.duration ??
      WrappedSlideScope.maybeOf(context)?.duration ??
      const Duration(seconds: 8);

  @override
  double? get settlesAt => widget.kenBurns.isStill
      ? 0
      : _length.inMicroseconds / Duration.microsecondsPerSecond;

  @override
  Widget buildMotion(BuildContext context) {
    final k = widget.kenBurns;
    final t = k.isStill
        ? 0.0
        : reduceMotion
        ? 0.0
        : progress(Duration.zero, _length, curve: k.curve);
    final scale = k.beginScale + (k.endScale - k.beginScale) * t;
    final align = Alignment.lerp(k.beginAlignment, k.endAlignment, t)!;
    Widget image = Image(
      image: widget.image,
      fit: widget.fit,
      width: double.infinity,
      height: double.infinity,
      gaplessPlayback: true,
      semanticLabel: widget.semanticLabel,
      excludeFromSemantics: widget.semanticLabel == null,
      frameBuilder: (context, child, frame, sync) {
        if (frame == null && !sync) {
          return widget.loadingBuilder?.call(context) ??
              const SizedBox.expand();
        }
        return child;
      },
      errorBuilder: (context, error, stack) =>
          widget.errorBuilder?.call(context) ?? const SizedBox.expand(),
    );
    if (scale != 1) {
      image = ClipRect(
        child: Transform.scale(scale: scale, alignment: align, child: image),
      );
    }
    final scrim = widget.scrim;
    if (scrim == null) return image;
    return Stack(
      fit: StackFit.expand,
      children: [
        image,
        IgnorePointer(
          child: DecoratedBox(decoration: BoxDecoration(gradient: scrim)),
        ),
      ],
    );
  }
}

/// A video played by the story's `videoAdapter`, in step with the story.
///
/// It plays while its slide is current and the story plays, pauses when
/// the viewer holds the screen or leaves the app, follows the mute button,
/// and holds the progress bar while it loads or buffers. It reports its
/// length for `WrappedDuration.matchVideo` and releases the player when the
/// slide leaves.
///
/// Video backgrounds use it; put it anywhere in a slide too, for a video
/// sticker beside your text:
///
/// ```dart
/// SizedBox(
///   width: 160,
///   height: 284,
///   child: WrappedVideo(
///     source: WrappedVideoSource.asset('assets/clip.mp4', looping: true),
///   ),
/// )
/// ```
class WrappedVideo extends StatefulWidget {
  /// Creates a video.
  const WrappedVideo({
    super.key,
    required this.source,
    this.fit = BoxFit.cover,
    this.scrim,
    this.loadingBuilder,
    this.errorBuilder,
    this.adapter,
    this.holdsProgress = true,
  });

  /// The video.
  final WrappedVideoSource source;

  /// How the video fills the widget.
  final BoxFit fit;

  /// Painted over the video, or `null`.
  final Gradient? scrim;

  /// Shown until the first frame.
  final WidgetBuilder? loadingBuilder;

  /// Shown when the video cannot be played, or there is no adapter.
  final WidgetBuilder? errorBuilder;

  /// Creates the player, or `null` for the story's `videoAdapter`.
  final WrappedVideoAdapter? adapter;

  /// Whether the story's progress bar waits while this video loads or
  /// buffers. Turn off for decorative clips.
  final bool holdsProgress;

  @override
  State<WrappedVideo> createState() => _WrappedVideoState();
}

class _WrappedVideoState extends State<WrappedVideo> {
  WrappedVideoController? _video;
  WrappedSlideContext? _slide;
  bool _ready = false;
  bool _failed = false;
  bool? _playing;
  double? _volume;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final slide = WrappedSlideScope.maybeOf(context);
    if (!identical(slide, _slide)) {
      _slide?.removeListener(_sync);
      _slide?.removeMedia(this);
      _slide = slide;
      _slide?.addListener(_sync);
    }
    if (_video == null && !_failed) _create();
  }

  @override
  void didUpdateWidget(WrappedVideo oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.source != widget.source ||
        oldWidget.adapter != widget.adapter) {
      _release();
      _failed = false;
      _create();
    }
  }

  void _create() {
    final adapter =
        widget.adapter ?? WrappedStoryScope.maybeOf(context)?.videoAdapter;
    if (adapter == null) {
      _failed = true;
      return;
    }
    final video = _video = adapter.create(widget.source);
    _ready = false;
    _playing = null;
    _volume = null;
    _reportBuffering(true);
    video.isBuffering.addListener(_onBuffering);
    video.error.addListener(_onError);
    unawaited(
      video.initialize().then(
        (_) {
          if (!mounted || !identical(video, _video)) return;
          setState(() => _ready = true);
          if (!widget.source.looping) {
            _slide?.reportMediaDuration(this, video.duration);
          }
          _reportBuffering(video.isBuffering.value);
          _sync();
        },
        onError: (Object _) {
          if (mounted && identical(video, _video)) _fail();
        },
      ),
    );
  }

  void _reportBuffering(bool buffering) {
    if (!widget.holdsProgress) return;
    _slide?.reportBuffering(this, buffering);
  }

  void _onBuffering() {
    final video = _video;
    if (video == null) return;
    _reportBuffering(!_ready || video.isBuffering.value);
  }

  void _onError() {
    if (_video?.error.value != null) _fail();
  }

  void _fail() {
    _slide?.reportBuffering(this, false);
    _slide?.reportMediaDuration(this, null);
    setState(() => _failed = true);
  }

  /// Plays, pauses and sets the volume to match the slide.
  void _sync() {
    final video = _video;
    if (video == null || !_ready || _failed) return;
    final slide = _slide;
    final play = slide?.isPlaying ?? true;
    final volume = (slide?.isMuted ?? false) ? 0.0 : widget.source.volume;
    if (volume != _volume) {
      _volume = volume;
      unawaited(video.setVolume(volume));
    }
    if (play != _playing) {
      _playing = play;
      unawaited(play ? video.play() : video.pause());
    }
  }

  void _release() {
    final video = _video;
    if (video == null) return;
    _video = null;
    video.isBuffering.removeListener(_onBuffering);
    video.error.removeListener(_onError);
    _slide?.removeMedia(this);
    // Silence it at once, so no sound outlives the slide.
    unawaited(video.setVolume(0));
    unawaited(video.pause());
    unawaited(video.dispose());
  }

  @override
  void dispose() {
    _release();
    _slide?.removeListener(_sync);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final video = _video;
    Widget child;
    if (_failed || video == null) {
      child = widget.errorBuilder?.call(context) ?? const SizedBox.expand();
    } else if (!_ready) {
      child = widget.loadingBuilder?.call(context) ?? const SizedBox.expand();
    } else {
      final aspect = video.aspectRatio ?? 16 / 9;
      child = ClipRect(
        child: FittedBox(
          fit: widget.fit,
          child: SizedBox(
            width: 1000 * aspect,
            height: 1000,
            child: video.buildView(context),
          ),
        ),
      );
    }
    final scrim = widget.scrim;
    return ExcludeSemantics(
      child: Stack(
        fit: StackFit.expand,
        children: [
          child,
          if (scrim != null)
            IgnorePointer(
              child: DecoratedBox(decoration: BoxDecoration(gradient: scrim)),
            ),
        ],
      ),
    );
  }
}

/// Builds a slide's [WrappedBackground]. Not exported.
class WrappedBackgroundView extends StatelessWidget {
  /// Creates the background of a slide.
  const WrappedBackgroundView({
    super.key,
    required this.background,
    required this.slide,
  });

  /// The background.
  final WrappedBackground background;

  /// The slide's context.
  final WrappedSlideContext slide;

  @override
  Widget build(BuildContext context) {
    final b = background;
    switch (b.kind) {
      case WrappedBackgroundKind.glow:
        return const SizedBox.expand();
      case WrappedBackgroundKind.color:
        return ColoredBox(color: b.color!, child: const SizedBox.expand());
      case WrappedBackgroundKind.gradient:
        return DecoratedBox(
          decoration: BoxDecoration(gradient: b.gradient),
          child: const SizedBox.expand(),
        );
      case WrappedBackgroundKind.image:
        return WrappedImage(
          image: b.image!,
          fit: b.fit,
          kenBurns: b.kenBurns ?? KenBurns.none,
          scrim: b.scrim,
          loadingBuilder: b.loadingBuilder,
          errorBuilder: b.errorBuilder,
        );
      case WrappedBackgroundKind.video:
        return WrappedVideo(
          source: b.video!,
          fit: b.fit,
          scrim: b.scrim,
          loadingBuilder: b.loadingBuilder,
          errorBuilder: b.errorBuilder,
        );
      case WrappedBackgroundKind.builder:
        return b.builder!(context, slide);
    }
  }
}
