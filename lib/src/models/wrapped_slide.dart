import 'package:flutter/widgets.dart';

import '../controller/wrapped_controller.dart';
import '../widgets/wrapped_scope.dart';
import 'wrapped_duration.dart';
import 'wrapped_media.dart';

/// Builds a slide's content or overlay.
typedef WrappedSlideBuilder =
    Widget Function(BuildContext context, WrappedSlideContext slide);

/// What a [WrappedCue] does.
enum WrappedCueKind {
  /// Pulses the glow and speeds up the dust.
  kick,

  /// Fires paper confetti from both bottom corners.
  cannons,

  /// Lets confetti fall from the top for a while.
  rain,

  /// Calls your function.
  callback,
}

/// Something that happens at a set time after a slide becomes active, such
/// as a confetti burst when a number lands.
///
/// Cues follow the slide's pause-aware clock: holding the screen delays
/// them too. They do not fire with reduce motion on, except
/// [WrappedCue.call].
@immutable
class WrappedCue {
  /// Pulses the glow with [strength] (1 is a normal beat).
  const WrappedCue.kick(this.at, {this.strength = 1})
    : kind = WrappedCueKind.kick,
      count = 0,
      length = Duration.zero,
      callback = null;

  /// Fires [count] papers from the bottom corners.
  const WrappedCue.cannons(this.at, {this.count = 150})
    : kind = WrappedCueKind.cannons,
      strength = 0,
      length = Duration.zero,
      callback = null;

  /// Rains confetti from the top for [length].
  const WrappedCue.rain(
    this.at, {
    this.length = const Duration(milliseconds: 4500),
  }) : kind = WrappedCueKind.rain,
       strength = 0,
       count = 0,
       callback = null;

  /// Calls [callback] with the story's controller.
  const WrappedCue.call(
    this.at,
    void Function(WrappedController controller) this.callback,
  ) : kind = WrappedCueKind.callback,
      strength = 0,
      count = 0,
      length = Duration.zero;

  /// Time after the slide becomes active.
  final Duration at;

  /// What the cue does.
  final WrappedCueKind kind;

  /// Strength of a kick.
  final double strength;

  /// Papers fired by cannons.
  final int count;

  /// How long rain falls.
  final Duration length;

  /// The function a callback cue calls.
  final void Function(WrappedController controller)? callback;

  @override
  bool operator ==(Object other) =>
      other is WrappedCue &&
      other.at == at &&
      other.kind == kind &&
      other.strength == strength &&
      other.count == count &&
      other.length == length &&
      other.callback == callback;

  @override
  int get hashCode => Object.hash(at, kind, strength, count, length, callback);
}

/// One screen of a story.
///
/// A slide is layers, back to front:
///
/// 1. [background]: the shared glow, a colour, gradient, image, video or
///    your own widget.
/// 2. Dust and confetti.
/// 3. The content from [builder], laid out on the theme's 405 × 720 design
///    grid and centred between the progress bars and the footer. Its height
///    tells the glow how much room to leave.
/// 4. [overlayBuilder]: a full-bleed layer on the design grid for stickers,
///    badges and buttons placed anywhere.
///
/// Any of them can hold any widget, so text-only, image, video and
/// mixed-media slides are all the same thing:
///
/// ```dart
/// WrappedSlide(
///   id: 'minutes',
///   title: 'Minutes listened',
///   background: WrappedBackground.video(
///     WrappedVideoSource.network(url, looping: true),
///   ),
///   cues: const [WrappedCue.cannons(Duration(milliseconds: 1300))],
///   builder: (context, slide) => const RevealWordByWord('48,210 minutes'),
/// )
/// ```
@immutable
class WrappedSlide {
  /// Creates a slide.
  const WrappedSlide({
    required this.id,
    this.builder,
    this.title = '',
    this.duration = WrappedDuration.standard,
    this.background = const WrappedBackground.glow(),
    this.overlayBuilder,
    this.contentAlignment = Alignment.center,
    this.contentPadding,
    this.glowExtent,
    this.cues = const [],
    this.preloadImages = const [],
    this.shareable = true,
    this.sound,
    this.audio,
    this.semanticLabel,
  }) : assert(glowExtent == null || (glowExtent >= 0 && glowExtent <= 1));

  /// A full-bleed photo with Ken Burns motion and a scrim, and optional
  /// content such as a caption on top.
  factory WrappedSlide.image({
    required String id,
    required ImageProvider image,
    WrappedSlideBuilder? builder,
    String title = '',
    WrappedDuration duration = WrappedDuration.standard,
    BoxFit fit = BoxFit.cover,
    KenBurns kenBurns = const KenBurns(),
    Gradient? scrim = WrappedBackground.defaultScrim,
    WidgetBuilder? loadingBuilder,
    WidgetBuilder? errorBuilder,
    WrappedSlideBuilder? overlayBuilder,
    AlignmentGeometry contentAlignment = Alignment.bottomCenter,
    List<WrappedCue> cues = const [],
    List<ImageProvider> preloadImages = const [],
    bool shareable = true,
    String? semanticLabel,
  }) {
    return WrappedSlide(
      id: id,
      builder: builder,
      title: title,
      duration: duration,
      background: WrappedBackground.image(
        image,
        fit: fit,
        kenBurns: kenBurns,
        scrim: scrim,
        loadingBuilder: loadingBuilder,
        errorBuilder: errorBuilder,
      ),
      overlayBuilder: overlayBuilder,
      contentAlignment: contentAlignment,
      cues: cues,
      preloadImages: preloadImages,
      shareable: shareable,
      semanticLabel: semanticLabel,
    );
  }

  /// A full-bleed video, as long as the video by default, with optional
  /// content on top. Needs a `videoAdapter` on the story, such as
  /// `wrapped_story_video`'s.
  factory WrappedSlide.video({
    required String id,
    required WrappedVideoSource video,
    WrappedSlideBuilder? builder,
    String title = '',
    WrappedDuration duration = const WrappedDuration.matchVideo(),
    BoxFit fit = BoxFit.cover,
    Gradient? scrim = WrappedBackground.defaultScrim,
    WidgetBuilder? loadingBuilder,
    WidgetBuilder? errorBuilder,
    WrappedSlideBuilder? overlayBuilder,
    AlignmentGeometry contentAlignment = Alignment.bottomCenter,
    List<WrappedCue> cues = const [],
    bool shareable = true,
    String? semanticLabel,
  }) {
    return WrappedSlide(
      id: id,
      builder: builder,
      title: title,
      duration: duration,
      background: WrappedBackground.video(
        video,
        fit: fit,
        scrim: scrim,
        loadingBuilder: loadingBuilder,
        errorBuilder: errorBuilder,
      ),
      overlayBuilder: overlayBuilder,
      contentAlignment: contentAlignment,
      cues: cues,
      shareable: shareable,
      semanticLabel: semanticLabel,
    );
  }

  /// A stable identifier, reported to analytics callbacks.
  final String id;

  /// Builds the slide's content. `null` for a slide that is only a
  /// background.
  final WrappedSlideBuilder? builder;

  /// A short title, shown in the overview grid and read by screen readers.
  final String title;

  /// How long the slide plays.
  final WrappedDuration duration;

  /// The layer behind everything else.
  final WrappedBackground background;

  /// Builds a full-bleed layer above the content, on the design grid. Use a
  /// `Stack` with `Positioned` children to place stickers anywhere.
  final WrappedSlideBuilder? overlayBuilder;

  /// Where the content sits inside the padded design grid.
  final AlignmentGeometry contentAlignment;

  /// Space around the content in design units, or `null` for
  /// `WrappedTheme.contentPadding`.
  final EdgeInsetsGeometry? contentPadding;

  /// How much of the frame's height the glow keeps clear, 0..1. `null`
  /// measures the content.
  final double? glowExtent;

  /// Things that happen at set times while the slide plays.
  final List<WrappedCue> cues;

  /// Images to precache while the slide before this one plays. Image
  /// backgrounds are precached without being listed.
  final List<ImageProvider> preloadImages;

  /// Whether the footer shows the share button on this slide.
  final bool shareable;

  /// Whether the slide makes sound, so the footer shows the mute button.
  /// `null` decides from [background] and [audio].
  final bool? sound;

  /// A soundtrack for the story's `audioAdapter` to play on this slide.
  final WrappedMediaSource? audio;

  /// Read by screen readers instead of [title].
  final String? semanticLabel;

  /// Whether the footer shows the mute button on this slide.
  bool get hasSound =>
      sound ??
      (background.kind == WrappedBackgroundKind.video || audio != null);

  /// Every image to precache before the slide shows.
  List<ImageProvider> get imagesToPrecache => [
    if (background.image != null) background.image!,
    ...preloadImages,
  ];

  @override
  String toString() => 'WrappedSlide($id)';
}
