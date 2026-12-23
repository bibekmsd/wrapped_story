import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../widgets/wrapped_scope.dart';
import 'wrapped_theme.dart';

/// Builds a full-bleed layer of a slide, such as a custom background.
typedef WrappedLayerBuilder =
    Widget Function(BuildContext context, WrappedSlideContext slide);

/// Where a [WrappedMediaSource] is loaded from.
enum WrappedMediaSourceType {
  /// An `http` or `https` URL.
  network,

  /// A file bundled with the app (or with a [WrappedMediaSource.package]).
  asset,

  /// A path on the device. Not available on the web.
  file,
}

/// A video or audio file for a media adapter to load.
///
/// The core package only describes the file; an adapter such as
/// `wrapped_story_video` turns it into a player.
@immutable
class WrappedMediaSource {
  /// A file at [url].
  const WrappedMediaSource.network(String url, {this.headers = const {}})
    : type = WrappedMediaSourceType.network,
      location = url,
      package = null;

  /// A bundled asset called [name], from [package] if given.
  const WrappedMediaSource.asset(String name, {this.package})
    : type = WrappedMediaSourceType.asset,
      location = name,
      headers = const {};

  /// A file on the device at [path].
  const WrappedMediaSource.file(String path)
    : type = WrappedMediaSourceType.file,
      location = path,
      package = null,
      headers = const {};

  /// Where the file is loaded from.
  final WrappedMediaSourceType type;

  /// The URL, asset name or file path.
  final String location;

  /// The package that bundles an asset source.
  final String? package;

  /// HTTP headers for a network source.
  final Map<String, String> headers;

  @override
  bool operator ==(Object other) =>
      other is WrappedMediaSource &&
      other.runtimeType == runtimeType &&
      other.type == type &&
      other.location == location &&
      other.package == package &&
      mapEquals(other.headers, headers);

  @override
  int get hashCode => Object.hash(
    type,
    location,
    package,
    Object.hashAllUnordered(headers.keys),
  );

  @override
  String toString() => '${type.name}($location)';
}

/// A video for a slide: the file plus how to play it.
@immutable
class WrappedVideoSource extends WrappedMediaSource {
  /// A video at [url].
  const WrappedVideoSource.network(
    super.url, {
    super.headers,
    this.looping = false,
    this.volume = 1,
  }) : super.network();

  /// A bundled video asset.
  const WrappedVideoSource.asset(
    super.name, {
    super.package,
    this.looping = false,
    this.volume = 1,
  }) : super.asset();

  /// A video file on the device. Not available on the web.
  const WrappedVideoSource.file(
    super.path, {
    this.looping = false,
    this.volume = 1,
  }) : super.file();

  /// Whether the video starts again when it ends. A looping video does not
  /// report its length, so `WrappedDuration.matchVideo` uses its fallback.
  final bool looping;

  /// Volume from 0 to 1 while the story is not muted.
  final double volume;

  @override
  bool operator ==(Object other) =>
      super == other &&
      other is WrappedVideoSource &&
      other.looping == looping &&
      other.volume == volume;

  @override
  int get hashCode => Object.hash(super.hashCode, looping, volume);
}

/// A slow pan and zoom for still images, known as the Ken Burns effect.
///
/// The motion runs over the slide's duration (or [duration]) and freezes
/// while the story is paused.
@immutable
class KenBurns {
  /// Creates a pan and zoom.
  const KenBurns({
    this.beginScale = 1.0,
    this.endScale = 1.15,
    this.beginAlignment = Alignment.center,
    this.endAlignment = const Alignment(0.25, -0.2),
    this.duration,
    this.curve = Curves.easeInOutSine,
  }) : assert(beginScale >= 1 && endScale >= 1);

  /// No motion.
  static const KenBurns none = KenBurns(
    endScale: 1,
    endAlignment: Alignment.center,
  );

  /// Zoom at the start.
  final double beginScale;

  /// Zoom at the end.
  final double endScale;

  /// The point of the image kept in view at the start.
  final Alignment beginAlignment;

  /// The point of the image kept in view at the end.
  final Alignment endAlignment;

  /// How long the motion takes. Defaults to the slide's duration, or eight
  /// seconds for a manual slide.
  final Duration? duration;

  /// The motion's easing.
  final Curve curve;

  /// Whether this moves at all.
  bool get isStill => beginScale == endScale && beginAlignment == endAlignment;

  @override
  bool operator ==(Object other) =>
      other is KenBurns &&
      other.beginScale == beginScale &&
      other.endScale == endScale &&
      other.beginAlignment == beginAlignment &&
      other.endAlignment == endAlignment &&
      other.duration == duration &&
      other.curve == curve;

  @override
  int get hashCode => Object.hash(
    beginScale,
    endScale,
    beginAlignment,
    endAlignment,
    duration,
    curve,
  );
}

/// What a [WrappedBackground] paints.
enum WrappedBackgroundKind {
  /// The story's shared topographic glow.
  glow,

  /// A solid colour.
  color,

  /// A gradient.
  gradient,

  /// An image, optionally with Ken Burns motion.
  image,

  /// A video, played by the story's video adapter.
  video,

  /// Your own widget.
  builder,
}

/// The layer behind a slide's content.
///
/// ```dart
/// WrappedBackground.glow()                       // the default
/// WrappedBackground.image(NetworkImage(url))     // Ken Burns + scrim
/// WrappedBackground.video(WrappedVideoSource.network(url))
/// WrappedBackground.builder((context, slide) => MyLottie())
/// ```
///
/// Images, videos and builders cover the shared glow. Confetti and dust
/// float above the background and below the content.
@immutable
class WrappedBackground {
  /// The story's shared topographic glow. Consecutive glow slides share one
  /// animated background that drifts between them; [palette] fades in when
  /// the slide becomes active.
  const WrappedBackground.glow({this.palette})
    : kind = WrappedBackgroundKind.glow,
      color = null,
      gradient = null,
      image = null,
      video = null,
      builder = null,
      fit = BoxFit.cover,
      kenBurns = null,
      scrim = null,
      loadingBuilder = null,
      errorBuilder = null;

  /// A solid [color].
  const WrappedBackground.color(Color this.color)
    : kind = WrappedBackgroundKind.color,
      palette = null,
      gradient = null,
      image = null,
      video = null,
      builder = null,
      fit = BoxFit.cover,
      kenBurns = null,
      scrim = null,
      loadingBuilder = null,
      errorBuilder = null;

  /// A [gradient] filling the frame.
  const WrappedBackground.gradient(Gradient this.gradient)
    : kind = WrappedBackgroundKind.gradient,
      palette = null,
      color = null,
      image = null,
      video = null,
      builder = null,
      fit = BoxFit.cover,
      kenBurns = null,
      scrim = null,
      loadingBuilder = null,
      errorBuilder = null;

  /// A full-bleed [image] with slow Ken Burns motion and a [scrim] that
  /// keeps text readable.
  ///
  /// The image of the next slide is precached while this one plays. While
  /// it loads the shared glow shows through; [loadingBuilder] and
  /// [errorBuilder] can replace that.
  const WrappedBackground.image(
    ImageProvider this.image, {
    this.fit = BoxFit.cover,
    this.kenBurns = const KenBurns(),
    this.scrim = defaultScrim,
    this.loadingBuilder,
    this.errorBuilder,
  }) : kind = WrappedBackgroundKind.image,
       palette = null,
       color = null,
       gradient = null,
       video = null,
       builder = null;

  /// A full-bleed [video], played by the story's `videoAdapter`.
  ///
  /// It plays and pauses with the story, follows the mute button, and pauses
  /// the progress bar while it buffers. Use `WrappedDuration.matchVideo()`
  /// to make the slide as long as the video.
  const WrappedBackground.video(
    WrappedVideoSource this.video, {
    this.fit = BoxFit.cover,
    this.scrim = defaultScrim,
    this.loadingBuilder,
    this.errorBuilder,
  }) : kind = WrappedBackgroundKind.video,
       palette = null,
       color = null,
       gradient = null,
       image = null,
       builder = null,
       kenBurns = null;

  /// Your own widget, given the slide's context so it can follow the
  /// story's clock.
  const WrappedBackground.builder(WrappedLayerBuilder this.builder)
    : kind = WrappedBackgroundKind.builder,
      palette = null,
      color = null,
      gradient = null,
      image = null,
      video = null,
      fit = BoxFit.cover,
      kenBurns = null,
      scrim = null,
      loadingBuilder = null,
      errorBuilder = null;

  /// A dark fade at the top and bottom, under the progress bars and the
  /// footer.
  static const Gradient defaultScrim = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      Color(0x8C000000),
      Color(0x14000000),
      Color(0x26000000),
      Color(0xB3000000),
    ],
    stops: [0, 0.28, 0.6, 1],
  );

  /// What this background paints.
  final WrappedBackgroundKind kind;

  /// The glow colours for a [WrappedBackgroundKind.glow] slide, or `null`
  /// for the theme's.
  final TopoGlowPalette? palette;

  /// The colour of a [WrappedBackgroundKind.color] background.
  final Color? color;

  /// The gradient of a [WrappedBackgroundKind.gradient] background.
  final Gradient? gradient;

  /// The image of a [WrappedBackgroundKind.image] background.
  final ImageProvider? image;

  /// The video of a [WrappedBackgroundKind.video] background.
  final WrappedVideoSource? video;

  /// Builds a [WrappedBackgroundKind.builder] background.
  final WrappedLayerBuilder? builder;

  /// How an image or video fills the frame.
  final BoxFit fit;

  /// Pan and zoom for an image.
  final KenBurns? kenBurns;

  /// Painted over an image or video. `null` for none.
  final Gradient? scrim;

  /// Shown while an image or video loads.
  final WidgetBuilder? loadingBuilder;

  /// Shown when an image or video cannot be loaded.
  final WidgetBuilder? errorBuilder;

  /// Whether this shows the shared glow.
  bool get isGlow => kind == WrappedBackgroundKind.glow;

  @override
  bool operator ==(Object other) =>
      other is WrappedBackground &&
      other.kind == kind &&
      other.palette == palette &&
      other.color == color &&
      other.gradient == gradient &&
      other.image == image &&
      other.video == video &&
      other.builder == builder &&
      other.fit == fit &&
      other.kenBurns == kenBurns &&
      other.scrim == scrim &&
      other.loadingBuilder == loadingBuilder &&
      other.errorBuilder == errorBuilder;

  @override
  int get hashCode => Object.hash(
    kind,
    palette,
    color,
    gradient,
    image,
    video,
    builder,
    fit,
    kenBurns,
    scrim,
    loadingBuilder,
    errorBuilder,
  );
}
