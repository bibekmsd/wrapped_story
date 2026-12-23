import 'package:flutter/foundation.dart';

/// How a [WrappedDuration] decides when a slide ends.
enum WrappedDurationKind {
  /// The slide advances after a fixed time.
  fixed,

  /// The slide never advances on its own; the viewer taps to move on.
  manual,

  /// The slide lasts as long as its longest video, once that is known.
  matchVideo,
}

/// How long a slide stays on screen before the story moves on.
///
/// ```dart
/// WrappedDuration.fixed(Duration(seconds: 7))
/// WrappedDuration.manual()            // wait for a tap, like a title card
/// WrappedDuration.matchVideo()        // as long as the slide's video
/// ```
///
/// Time only counts while the story plays: holding to pause, the overview
/// grid, the app going to the background and a buffering video all stop
/// it.
@immutable
class WrappedDuration {
  /// A slide that advances after [duration].
  const WrappedDuration.fixed(Duration this.duration)
    : kind = WrappedDurationKind.fixed,
      fallback = null,
      extra = Duration.zero;

  /// A slide that waits for the viewer. Its progress bar shows as full.
  const WrappedDuration.manual()
    : kind = WrappedDurationKind.manual,
      duration = null,
      fallback = null,
      extra = Duration.zero;

  /// A slide that lasts as long as its longest `WrappedVideo`, plus
  /// [extra].
  ///
  /// Until a video reports its length (or when the slide has none, or the
  /// video fails to load), the slide uses [fallback].
  const WrappedDuration.matchVideo({
    Duration this.fallback = const Duration(seconds: 15),
    this.extra = Duration.zero,
  }) : kind = WrappedDurationKind.matchVideo,
       duration = null;

  /// The default slide length: seven seconds.
  static const WrappedDuration standard = WrappedDuration.fixed(
    Duration(seconds: 7),
  );

  /// Which rule this duration follows.
  final WrappedDurationKind kind;

  /// The length of a [WrappedDurationKind.fixed] slide.
  final Duration? duration;

  /// The length of a [WrappedDurationKind.matchVideo] slide whose video
  /// length is not known.
  final Duration? fallback;

  /// Time added after the video ends, for [WrappedDurationKind.matchVideo].
  final Duration extra;

  /// Whether the slide waits for the viewer instead of advancing.
  bool get isManual => kind == WrappedDurationKind.manual;

  /// The slide's length given the longest video length reported so far, or
  /// `null` for a manual slide.
  Duration? resolve(Duration? videoLength) {
    switch (kind) {
      case WrappedDurationKind.fixed:
        return duration;
      case WrappedDurationKind.manual:
        return null;
      case WrappedDurationKind.matchVideo:
        if (videoLength == null || videoLength <= Duration.zero) {
          return fallback;
        }
        return videoLength + extra;
    }
  }

  @override
  bool operator ==(Object other) =>
      other is WrappedDuration &&
      other.kind == kind &&
      other.duration == duration &&
      other.fallback == fallback &&
      other.extra == extra;

  @override
  int get hashCode => Object.hash(kind, duration, fallback, extra);

  @override
  String toString() => switch (kind) {
    WrappedDurationKind.fixed => 'WrappedDuration.fixed($duration)',
    WrappedDurationKind.manual => 'WrappedDuration.manual()',
    WrappedDurationKind.matchVideo =>
      'WrappedDuration.matchVideo(fallback: $fallback, extra: $extra)',
  };
}
