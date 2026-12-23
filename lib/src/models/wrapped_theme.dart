import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../widgets/wrapped_scope.dart';

/// The eight colours of the topographic glow, from the clear middle of the
/// frame ([base]) out to the hottest band at the edges ([band7]).
///
/// The defaults ([TopoGlowPalette.ember]) are the dark, saffron, coral and
/// lilac ramp of the original design.
@immutable
class TopoGlowPalette {
  /// Creates a palette.
  const TopoGlowPalette({
    required this.base,
    required this.band1,
    required this.band2,
    required this.band3,
    required this.band4,
    required this.band5,
    required this.band6,
    required this.band7,
  });

  /// Dark brown, ember, saffron, cream, coral and lilac. The default.
  static const TopoGlowPalette ember = TopoGlowPalette(
    base: Color(0xFF150E0D),
    band1: Color(0xFF45160E),
    band2: Color(0xFFBD450F),
    band3: Color(0xFFFF9E29),
    band4: Color(0xFFFFDB94),
    band5: Color(0xFFF7664D),
    band6: Color(0xFFB385F2),
    band7: Color(0xFF54339E),
  );

  /// Deep navy, blue, cyan, mint and periwinkle.
  static const TopoGlowPalette ocean = TopoGlowPalette(
    base: Color(0xFF070B14),
    band1: Color(0xFF0B1F3A),
    band2: Color(0xFF0F4C81),
    band3: Color(0xFF1E90C8),
    band4: Color(0xFF9FE7F5),
    band5: Color(0xFF39C3B0),
    band6: Color(0xFF7A7BF2),
    band7: Color(0xFF2C2A7A),
  );

  /// Near-black green, emerald, mint, teal and violet.
  static const TopoGlowPalette aurora = TopoGlowPalette(
    base: Color(0xFF050D0B),
    band1: Color(0xFF0B2A22),
    band2: Color(0xFF11694F),
    band3: Color(0xFF2BD38D),
    band4: Color(0xFFD3FFE4),
    band5: Color(0xFF3FC9D8),
    band6: Color(0xFF9C7BF5),
    band7: Color(0xFF3A2A86),
  );

  /// Greys, for brand colours laid over the top.
  static const TopoGlowPalette mono = TopoGlowPalette(
    base: Color(0xFF0B0B0C),
    band1: Color(0xFF1C1C1F),
    band2: Color(0xFF3A3A40),
    band3: Color(0xFF8A8A93),
    band4: Color(0xFFF2F2F4),
    band5: Color(0xFFB5B5BD),
    band6: Color(0xFF6E6E78),
    band7: Color(0xFF2A2A30),
  );

  /// The colour of the clear middle, behind the content.
  final Color base;

  /// The faint first band around the content.
  final Color band1;

  /// The second band.
  final Color band2;

  /// The third band, the main glow colour.
  final Color band3;

  /// The bright crest.
  final Color band4;

  /// The band past the crest.
  final Color band5;

  /// The cool outer band.
  final Color band6;

  /// The outermost band, at the very edges.
  final Color band7;

  /// All eight colours, from [base] to [band7].
  List<Color> get colors => [
    base,
    band1,
    band2,
    band3,
    band4,
    band5,
    band6,
    band7,
  ];

  /// A gradient in the same colours, used where fragment shaders are not
  /// available and while the shader loads.
  Gradient get fallbackGradient => RadialGradient(
    radius: 0.62,
    colors: [base, base, band2, band3, band6],
    stops: const [0, 0.6, 0.78, 0.9, 1.04],
    transform: const _EllipseTransform(1.9),
  );

  /// Interpolates between two palettes.
  static TopoGlowPalette lerp(TopoGlowPalette a, TopoGlowPalette b, double t) {
    if (identical(a, b) || t <= 0) return a;
    if (t >= 1) return b;
    return TopoGlowPalette(
      base: Color.lerp(a.base, b.base, t)!,
      band1: Color.lerp(a.band1, b.band1, t)!,
      band2: Color.lerp(a.band2, b.band2, t)!,
      band3: Color.lerp(a.band3, b.band3, t)!,
      band4: Color.lerp(a.band4, b.band4, t)!,
      band5: Color.lerp(a.band5, b.band5, t)!,
      band6: Color.lerp(a.band6, b.band6, t)!,
      band7: Color.lerp(a.band7, b.band7, t)!,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is TopoGlowPalette && listEquals(other.colors, colors);

  @override
  int get hashCode => Object.hashAll(colors);
}

/// Stretches a radial gradient vertically into an ellipse.
class _EllipseTransform extends GradientTransform {
  const _EllipseTransform(this.stretch);

  final double stretch;

  @override
  Matrix4 transform(Rect bounds, {TextDirection? textDirection}) {
    final cy = bounds.center.dy;
    return Matrix4.diagonal3Values(1, stretch, 1)
      ..setTranslationRaw(0, cy * (1 - stretch), 0);
  }
}

/// Colours and visibility of the story's controls: progress bars, footer
/// buttons, toast and overview grid.
@immutable
class WrappedChromeTheme {
  /// Creates a chrome theme.
  const WrappedChromeTheme({
    this.showProgressBars = true,
    this.showFooter = true,
    this.showOverviewButton = true,
    this.showShareButton = true,
    this.showMuteButton = true,
    this.progressTrackColor = const Color(0x4DFFFFFF),
    this.progressFillColor = const Color(0xFFFFFFFF),
    this.glassColor = const Color(0xC71A100E),
    this.glassBorderColor = const Color(0x3DFFFFFF),
    this.glassContentColor = const Color(0xFFFFF3DF),
    this.toastColor = const Color(0xFFFFF3DF),
    this.toastTextColor = const Color(0xFF251403),
    this.overviewColor = const Color(0xF7150E0D),
    this.overviewCurrentColor = const Color(0xFFD97F0B),
  });

  /// Whether the segmented bars at the top are shown.
  final bool showProgressBars;

  /// Whether the footer with its buttons is shown.
  final bool showFooter;

  /// Whether the footer shows the button that opens the overview grid.
  final bool showOverviewButton;

  /// Whether the footer shows a share button on slides that allow it
  /// (`WrappedSlide.shareable`).
  final bool showShareButton;

  /// Whether the footer shows a mute button on slides with sound
  /// (`WrappedSlide.hasSound`).
  final bool showMuteButton;

  /// The unfilled part of each progress bar.
  final Color progressTrackColor;

  /// The filled part of each progress bar.
  final Color progressFillColor;

  /// Fill of the round footer buttons.
  final Color glassColor;

  /// Border of the round footer buttons.
  final Color glassBorderColor;

  /// Icons and text on the footer buttons.
  final Color glassContentColor;

  /// Background of toast messages.
  final Color toastColor;

  /// Text of toast messages.
  final Color toastTextColor;

  /// Background of the overview grid.
  final Color overviewColor;

  /// The current slide's tile in the overview grid.
  final Color overviewCurrentColor;

  /// Returns a copy with the given fields replaced.
  WrappedChromeTheme copyWith({
    bool? showProgressBars,
    bool? showFooter,
    bool? showOverviewButton,
    bool? showShareButton,
    bool? showMuteButton,
    Color? progressTrackColor,
    Color? progressFillColor,
    Color? glassColor,
    Color? glassBorderColor,
    Color? glassContentColor,
    Color? toastColor,
    Color? toastTextColor,
    Color? overviewColor,
    Color? overviewCurrentColor,
  }) {
    return WrappedChromeTheme(
      showProgressBars: showProgressBars ?? this.showProgressBars,
      showFooter: showFooter ?? this.showFooter,
      showOverviewButton: showOverviewButton ?? this.showOverviewButton,
      showShareButton: showShareButton ?? this.showShareButton,
      showMuteButton: showMuteButton ?? this.showMuteButton,
      progressTrackColor: progressTrackColor ?? this.progressTrackColor,
      progressFillColor: progressFillColor ?? this.progressFillColor,
      glassColor: glassColor ?? this.glassColor,
      glassBorderColor: glassBorderColor ?? this.glassBorderColor,
      glassContentColor: glassContentColor ?? this.glassContentColor,
      toastColor: toastColor ?? this.toastColor,
      toastTextColor: toastTextColor ?? this.toastTextColor,
      overviewColor: overviewColor ?? this.overviewColor,
      overviewCurrentColor: overviewCurrentColor ?? this.overviewCurrentColor,
    );
  }

  List<Object?> get _props => [
    showProgressBars,
    showFooter,
    showOverviewButton,
    showShareButton,
    showMuteButton,
    progressTrackColor,
    progressFillColor,
    glassColor,
    glassBorderColor,
    glassContentColor,
    toastColor,
    toastTextColor,
    overviewColor,
    overviewCurrentColor,
  ];

  @override
  bool operator ==(Object other) =>
      other is WrappedChromeTheme && listEquals(other._props, _props);

  @override
  int get hashCode => Object.hashAll(_props);
}

/// How the story moves while it is dragged down to close, and as it springs
/// back when let go short of closing.
enum WrappedDismissStyle {
  /// Follows the finger, shrinking and rounding its corners like a card
  /// being put away. The Instagram story look.
  card,

  /// Follows the finger at full size.
  slide,

  /// Follows the finger and fades out as it goes.
  fade,

  /// Shrinks towards the centre and fades, without moving down.
  zoom,
}

/// How taps, holds, swipes and keys move through the story.
@immutable
class WrappedGestureConfig {
  /// Creates a gesture configuration.
  const WrappedGestureConfig({
    this.previousZoneFraction = 0.32,
    this.holdDelay = const Duration(milliseconds: 260),
    this.swipeThreshold = 45,
    this.enableTap = true,
    this.enableHold = true,
    this.enableSwipe = true,
    this.enableKeyboard = true,
    this.enableSwipeToDismiss = true,
    this.dismissThreshold = 120,
    this.dismissVelocity = 800,
    this.dismissStyle = WrappedDismissStyle.card,
  }) : assert(previousZoneFraction > 0 && previousZoneFraction < 1),
       assert(swipeThreshold > 0),
       assert(dismissThreshold > 0),
       assert(dismissVelocity > 0);

  /// The share of the frame's width, on the leading side, where a tap goes
  /// back. The rest goes forward. Mirrored for right-to-left text.
  final double previousZoneFraction;

  /// How long a press lasts before it pauses the story instead of counting
  /// as a tap.
  final Duration holdDelay;

  /// How far, in logical pixels, a horizontal swipe must travel to change
  /// slides.
  final double swipeThreshold;

  /// Whether taps move between slides.
  final bool enableTap;

  /// Whether pressing and holding pauses the story.
  final bool enableHold;

  /// Whether horizontal swipes move between slides.
  final bool enableSwipe;

  /// Whether the arrow keys move between slides and Space pauses, while the
  /// story has keyboard focus.
  final bool enableKeyboard;

  /// Whether dragging the story down closes it, like an Instagram story.
  /// Only takes effect when `WrappedStoryView.onDismissed` is set.
  final bool enableSwipeToDismiss;

  /// How far, in logical pixels, the story must be dragged down to close
  /// when it is let go slowly. A shorter drag springs back.
  final double dismissThreshold;

  /// How fast, in logical pixels per second, a downward fling closes the
  /// story whatever its distance.
  final double dismissVelocity;

  /// How the story moves while it is dragged down. For anything else, use
  /// `WrappedStoryView.dismissTransitionBuilder`.
  final WrappedDismissStyle dismissStyle;

  /// Returns a copy with the given fields replaced.
  WrappedGestureConfig copyWith({
    double? previousZoneFraction,
    Duration? holdDelay,
    double? swipeThreshold,
    bool? enableTap,
    bool? enableHold,
    bool? enableSwipe,
    bool? enableKeyboard,
    bool? enableSwipeToDismiss,
    double? dismissThreshold,
    double? dismissVelocity,
    WrappedDismissStyle? dismissStyle,
  }) {
    return WrappedGestureConfig(
      previousZoneFraction: previousZoneFraction ?? this.previousZoneFraction,
      holdDelay: holdDelay ?? this.holdDelay,
      swipeThreshold: swipeThreshold ?? this.swipeThreshold,
      enableTap: enableTap ?? this.enableTap,
      enableHold: enableHold ?? this.enableHold,
      enableSwipe: enableSwipe ?? this.enableSwipe,
      enableKeyboard: enableKeyboard ?? this.enableKeyboard,
      enableSwipeToDismiss: enableSwipeToDismiss ?? this.enableSwipeToDismiss,
      dismissThreshold: dismissThreshold ?? this.dismissThreshold,
      dismissVelocity: dismissVelocity ?? this.dismissVelocity,
      dismissStyle: dismissStyle ?? this.dismissStyle,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is WrappedGestureConfig &&
      other.previousZoneFraction == previousZoneFraction &&
      other.holdDelay == holdDelay &&
      other.swipeThreshold == swipeThreshold &&
      other.enableTap == enableTap &&
      other.enableHold == enableHold &&
      other.enableSwipe == enableSwipe &&
      other.enableKeyboard == enableKeyboard &&
      other.enableSwipeToDismiss == enableSwipeToDismiss &&
      other.dismissThreshold == dismissThreshold &&
      other.dismissVelocity == dismissVelocity &&
      other.dismissStyle == dismissStyle;

  @override
  int get hashCode => Object.hash(
    previousZoneFraction,
    holdDelay,
    swipeThreshold,
    enableTap,
    enableHold,
    enableSwipe,
    enableKeyboard,
    enableSwipeToDismiss,
    dismissThreshold,
    dismissVelocity,
    dismissStyle,
  );
}

String _defaultSlideLabel(int index, int count, String title) =>
    'Slide ${index + 1} of $count${title.isEmpty ? '' : ': $title'}';

/// Text read by screen readers and shown in the controls. Translate it for
/// your app.
@immutable
class WrappedLabels {
  /// Creates labels. The defaults are English.
  const WrappedLabels({
    this.previous = 'Previous slide',
    this.next = 'Next slide',
    this.overview = 'See all slides',
    this.overviewTitle = 'All slides',
    this.close = 'Close',
    this.share = 'Share',
    this.mute = 'Mute',
    this.unmute = 'Unmute',
    this.paused = 'Paused',
    this.shareUnavailable = 'Sharing is not set up',
    this.slide = _defaultSlideLabel,
  });

  /// The zone that goes back a slide.
  final String previous;

  /// The zone that goes forward a slide.
  final String next;

  /// The button that opens the overview grid.
  final String overview;

  /// Heading of the overview grid.
  final String overviewTitle;

  /// The button that closes the overview grid.
  final String close;

  /// The share button.
  final String share;

  /// The mute button while sound plays.
  final String mute;

  /// The mute button while muted.
  final String unmute;

  /// Announced when the story pauses.
  final String paused;

  /// Toast shown when the share button is pressed without
  /// `WrappedStoryView.onShare`.
  final String shareUnavailable;

  /// The label of a slide, from its index, the number of slides and its
  /// title. Defaults to "Slide 3 of 12: Title".
  final String Function(int index, int count, String title) slide;

  @override
  bool operator ==(Object other) =>
      other is WrappedLabels &&
      other.previous == previous &&
      other.next == next &&
      other.overview == overview &&
      other.overviewTitle == overviewTitle &&
      other.close == close &&
      other.share == share &&
      other.mute == mute &&
      other.unmute == unmute &&
      other.paused == paused &&
      other.shareUnavailable == shareUnavailable &&
      other.slide == slide;

  @override
  int get hashCode => Object.hash(
    previous,
    next,
    overview,
    overviewTitle,
    close,
    share,
    mute,
    unmute,
    paused,
    shareUnavailable,
    slide,
  );
}

/// How a story looks and responds: glow colours, text styles, the 9:16
/// frame, controls, gestures and labels.
///
/// Read it inside a slide with `WrappedTheme.of(context)`.
@immutable
class WrappedTheme {
  /// Creates a theme. The defaults follow the original dark saffron design.
  const WrappedTheme({
    this.glowPalette = TopoGlowPalette.ember,
    this.backgroundColor = const Color(0xFF150E0D),
    this.backdropColor = const Color(0xFF0C0807),
    this.textColor = const Color(0xFFFFF3DF),
    this.accentColor = const Color(0xFFF6B95A),
    this.mutedColor = const Color(0xFFD9B27C),
    this.highlightColor = const Color(0xFFFFB743),
    this.onHighlightColor = const Color(0xFF251403),
    this.fontFamily,
    this.headingFontFamily,
    this.designSize = const Size(405, 720),
    this.contentPadding = const EdgeInsets.fromLTRB(30, 26, 30, 38),
    this.cornerRadius = 18,
    this.landscapePadding = 20,
    this.transitionDuration = const Duration(milliseconds: 380),
    this.showDust = true,
    this.dustCount = 12,
    this.dustColor = const Color(0xFFFFE3AD),
    this.confettiColors = defaultConfettiColors,
    this.chrome = const WrappedChromeTheme(),
    this.gestures = const WrappedGestureConfig(),
    this.labels = const WrappedLabels(),
  }) : assert(dustCount >= 0);

  /// Front and back colours of the paper confetti: gold, orange, coral,
  /// lilac, cream and pink.
  static const List<(Color, Color)> defaultConfettiColors = [
    (Color(0xFFFFC24D), Color(0xFFB97A14)),
    (Color(0xFFFF8A1F), Color(0xFFA84F06)),
    (Color(0xFFFF5F4C), Color(0xFFA52C20)),
    (Color(0xFFB79BFF), Color(0xFF6A4BC0)),
    (Color(0xFFFFF1D6), Color(0xFFC9B48F)),
    (Color(0xFFFF9FC0), Color(0xFFB4557A)),
  ];

  /// The theme of the nearest story, or the default theme outside one.
  static WrappedTheme of(BuildContext context) =>
      WrappedStoryScope.maybeOf(context)?.theme ?? const WrappedTheme();

  /// Colours of the shared topographic glow.
  final TopoGlowPalette glowPalette;

  /// Fill of the frame behind every layer.
  final Color backgroundColor;

  /// Fill around the 9:16 frame when it is letterboxed.
  final Color backdropColor;

  /// Main text colour.
  final Color textColor;

  /// Eyebrows and highlighted words.
  final Color accentColor;

  /// Labels and secondary text.
  final Color mutedColor;

  /// Fill of call-to-action buttons and highlighted numbers.
  final Color highlightColor;

  /// Text on [highlightColor].
  final Color onHighlightColor;

  /// Font family of body text, or `null` for the platform default.
  final String? fontFamily;

  /// Font family of headings, or `null` for [fontFamily].
  final String? headingFontFamily;

  /// The virtual grid slides are laid out on. Content is designed at this
  /// size and scaled to fit the frame, like an Instagram Story on a
  /// 405 × 720 grid.
  final Size designSize;

  /// Space around a slide's content, in design units. The default keeps it
  /// between the progress bars and the footer.
  final EdgeInsets contentPadding;

  /// Corner radius of the frame when it is letterboxed, in design units.
  final double cornerRadius;

  /// Space around the frame in landscape windows, in logical pixels.
  final double landscapePadding;

  /// How long the previous slide takes to leave.
  final Duration transitionDuration;

  /// Whether slow gold dust floats over the background.
  final bool showDust;

  /// How many dust motes float at once.
  final int dustCount;

  /// Colour of the dust motes.
  final Color dustColor;

  /// Front and back colours of each kind of confetti paper.
  final List<(Color, Color)> confettiColors;

  /// The story's controls.
  final WrappedChromeTheme chrome;

  /// How the story responds to taps, holds, swipes and keys.
  final WrappedGestureConfig gestures;

  /// Text for screen readers and controls.
  final WrappedLabels labels;

  /// The default text style inside slides.
  TextStyle get bodyStyle => TextStyle(
    fontFamily: fontFamily,
    fontSize: 16,
    height: 1.3,
    fontWeight: FontWeight.w500,
    letterSpacing: -0.32,
    color: textColor,
  );

  /// A heading of [size] design units.
  TextStyle headingStyle(double size, {Color? color}) => TextStyle(
    fontFamily: headingFontFamily ?? fontFamily,
    fontSize: size,
    height: 1.08,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.025 * size,
    color: color ?? textColor,
  );

  /// The small accent line above a heading, such as "YOUR YEAR IN MUSIC".
  TextStyle get eyebrowStyle => bodyStyle.copyWith(
    fontWeight: FontWeight.w600,
    color: accentColor,
    letterSpacing: 0.2,
  );

  /// Labels such as "TOP GENRE".
  TextStyle get labelStyle => bodyStyle.copyWith(
    fontSize: 13,
    fontWeight: FontWeight.w600,
    color: mutedColor,
    letterSpacing: 0.1,
  );

  /// Returns a copy with the given fields replaced.
  WrappedTheme copyWith({
    TopoGlowPalette? glowPalette,
    Color? backgroundColor,
    Color? backdropColor,
    Color? textColor,
    Color? accentColor,
    Color? mutedColor,
    Color? highlightColor,
    Color? onHighlightColor,
    String? fontFamily,
    String? headingFontFamily,
    Size? designSize,
    EdgeInsets? contentPadding,
    double? cornerRadius,
    double? landscapePadding,
    Duration? transitionDuration,
    bool? showDust,
    int? dustCount,
    Color? dustColor,
    List<(Color, Color)>? confettiColors,
    WrappedChromeTheme? chrome,
    WrappedGestureConfig? gestures,
    WrappedLabels? labels,
  }) {
    return WrappedTheme(
      glowPalette: glowPalette ?? this.glowPalette,
      backgroundColor: backgroundColor ?? this.backgroundColor,
      backdropColor: backdropColor ?? this.backdropColor,
      textColor: textColor ?? this.textColor,
      accentColor: accentColor ?? this.accentColor,
      mutedColor: mutedColor ?? this.mutedColor,
      highlightColor: highlightColor ?? this.highlightColor,
      onHighlightColor: onHighlightColor ?? this.onHighlightColor,
      fontFamily: fontFamily ?? this.fontFamily,
      headingFontFamily: headingFontFamily ?? this.headingFontFamily,
      designSize: designSize ?? this.designSize,
      contentPadding: contentPadding ?? this.contentPadding,
      cornerRadius: cornerRadius ?? this.cornerRadius,
      landscapePadding: landscapePadding ?? this.landscapePadding,
      transitionDuration: transitionDuration ?? this.transitionDuration,
      showDust: showDust ?? this.showDust,
      dustCount: dustCount ?? this.dustCount,
      dustColor: dustColor ?? this.dustColor,
      confettiColors: confettiColors ?? this.confettiColors,
      chrome: chrome ?? this.chrome,
      gestures: gestures ?? this.gestures,
      labels: labels ?? this.labels,
    );
  }

  List<Object?> get _props => [
    glowPalette,
    backgroundColor,
    backdropColor,
    textColor,
    accentColor,
    mutedColor,
    highlightColor,
    onHighlightColor,
    fontFamily,
    headingFontFamily,
    designSize,
    contentPadding,
    cornerRadius,
    landscapePadding,
    transitionDuration,
    showDust,
    dustCount,
    dustColor,
    Object.hashAll(confettiColors),
    chrome,
    gestures,
    labels,
  ];

  @override
  bool operator ==(Object other) =>
      other is WrappedTheme && listEquals(other._props, _props);

  @override
  int get hashCode => Object.hashAll(_props);
}
