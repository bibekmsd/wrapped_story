import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import 'motion_state.dart';

WrapAlignment _wrapAlignment(TextAlign align, TextDirection direction) {
  switch (align) {
    case TextAlign.center:
      return WrapAlignment.center;
    case TextAlign.right:
      return direction == TextDirection.ltr
          ? WrapAlignment.end
          : WrapAlignment.start;
    case TextAlign.left:
      return direction == TextDirection.ltr
          ? WrapAlignment.start
          : WrapAlignment.end;
    case TextAlign.end:
      return WrapAlignment.end;
    case TextAlign.start:
    case TextAlign.justify:
      return WrapAlignment.start;
  }
}

CrossAxisAlignment _crossAlignment(TextAlign align, TextDirection direction) {
  switch (_wrapAlignment(align, direction)) {
    case WrapAlignment.center:
      return CrossAxisAlignment.center;
    case WrapAlignment.end:
      return CrossAxisAlignment.end;
    default:
      return CrossAxisAlignment.start;
  }
}

Duration _scale(Duration d, int times) => d * times;

/// One word or letter rising into place: fading in, unblurring and
/// straightening from a slight tilt.
Widget _rise({
  required double t,
  required double fontSize,
  required bool blur,
  required Widget child,
}) {
  if (t >= 1) return child;
  final inv = 1 - t;
  Widget result = Transform(
    alignment: Alignment.bottomLeft,
    transform: Matrix4.translationValues(0, 0.75 * fontSize * inv, 0)
      ..multiply(Matrix4.rotationZ(5 * math.pi / 180 * inv)),
    child: child,
  );
  final sigma = 7 * inv * fontSize / 40;
  if (blur && sigma > 0.05) {
    result = ImageFiltered(
      imageFilter: ui.ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
      child: result,
    );
  }
  return Opacity(opacity: t.clamp(0.0, 1.0), child: result);
}

/// Text that appears word by word, each word rising, unblurring and
/// straightening into place.
///
/// Put `|` in [text] to break the line there:
///
/// ```dart
/// RevealWordByWord(
///   'This was the year | you found your sound',
///   style: WrappedTheme.of(context).headingStyle(40),
///   delay: Duration(milliseconds: 200),
/// )
/// ```
///
/// Screen readers read the whole text at once. With reduce motion on, the
/// text is shown at once.
class RevealWordByWord extends StatefulWidget {
  /// Creates a word-by-word reveal.
  const RevealWordByWord(
    this.text, {
    super.key,
    this.style,
    this.textAlign = TextAlign.start,
    this.delay = Duration.zero,
    this.stagger = const Duration(milliseconds: 70),
    this.duration = const Duration(milliseconds: 750),
    this.curve = WrappedCurves.ease,
    this.blur = true,
    this.semanticsLabel,
  });

  /// The text. `|` breaks the line.
  final String text;

  /// The text style, merged over the surrounding `DefaultTextStyle`.
  final TextStyle? style;

  /// How lines are aligned.
  final TextAlign textAlign;

  /// Time before the first word moves.
  final Duration delay;

  /// Time between one word and the next.
  final Duration stagger;

  /// How long each word takes.
  final Duration duration;

  /// Easing of each word.
  final Curve curve;

  /// Whether words unblur as they appear. Turn off on very slow devices.
  final bool blur;

  /// Read by screen readers instead of [text].
  final String? semanticsLabel;

  /// When the last word has landed.
  Duration get totalDuration {
    final words = text.split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
    final n = words.where((w) => w != '|').length;
    return delay + _scale(stagger, math.max(0, n - 1)) + duration;
  }

  @override
  State<RevealWordByWord> createState() => _RevealWordByWordState();
}

class _RevealWordByWordState extends WrappedMotionState<RevealWordByWord> {
  @override
  double? get settlesAt =>
      widget.totalDuration.inMicroseconds / Duration.microsecondsPerSecond;

  @override
  Widget buildMotion(BuildContext context) {
    final style = DefaultTextStyle.of(context).style.merge(widget.style);
    final fontSize = style.fontSize ?? 16;
    final direction = Directionality.of(context);
    final lines = widget.text
        .split('|')
        .map((l) => l.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty))
        .toList();
    var i = 0;
    final children = <Widget>[];
    for (final words in lines) {
      final line = <Widget>[];
      for (final word in words) {
        final t = progress(
          widget.delay + _scale(widget.stagger, i++),
          widget.duration,
          curve: widget.curve,
        );
        line.add(
          _rise(
            t: t,
            fontSize: fontSize,
            blur: widget.blur,
            child: Text(word, style: style, textAlign: widget.textAlign),
          ),
        );
      }
      children.add(
        Wrap(
          alignment: _wrapAlignment(widget.textAlign, direction),
          spacing: fontSize * 0.26,
          children: line,
        ),
      );
    }
    return Semantics(
      label: widget.semanticsLabel ?? widget.text.replaceAll('|', ' '),
      child: ExcludeSemantics(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: _crossAlignment(widget.textAlign, direction),
          children: children,
        ),
      ),
    );
  }
}

/// Text that appears letter by letter, like the closing title of a story.
///
/// Put `|` in [text] to break the line there:
///
/// ```dart
/// RevealCharByChar('Happy|New|Year', style: theme.headingStyle(69))
/// ```
class RevealCharByChar extends StatefulWidget {
  /// Creates a letter-by-letter reveal.
  const RevealCharByChar(
    this.text, {
    super.key,
    this.style,
    this.textAlign = TextAlign.start,
    this.delay = Duration.zero,
    this.stagger = const Duration(milliseconds: 55),
    this.duration = const Duration(milliseconds: 750),
    this.curve = WrappedCurves.ease,
    this.blur = true,
    this.semanticsLabel,
  });

  /// The text. `|` breaks the line.
  final String text;

  /// The text style, merged over the surrounding `DefaultTextStyle`.
  final TextStyle? style;

  /// How lines are aligned.
  final TextAlign textAlign;

  /// Time before the first letter moves.
  final Duration delay;

  /// Time between one letter and the next.
  final Duration stagger;

  /// How long each letter takes.
  final Duration duration;

  /// Easing of each letter.
  final Curve curve;

  /// Whether letters unblur as they appear.
  final bool blur;

  /// Read by screen readers instead of [text].
  final String? semanticsLabel;

  /// When the last letter has landed.
  Duration get totalDuration {
    final n = text.replaceAll('|', '').characters.length;
    return delay + _scale(stagger, math.max(0, n - 1)) + duration;
  }

  @override
  State<RevealCharByChar> createState() => _RevealCharByCharState();
}

class _RevealCharByCharState extends WrappedMotionState<RevealCharByChar> {
  @override
  double? get settlesAt =>
      widget.totalDuration.inMicroseconds / Duration.microsecondsPerSecond;

  @override
  Widget buildMotion(BuildContext context) {
    final style = DefaultTextStyle.of(context).style.merge(widget.style);
    final fontSize = style.fontSize ?? 16;
    final direction = Directionality.of(context);
    var i = 0;
    final lines = <Widget>[];
    for (final line in widget.text.split('|')) {
      final letters = <Widget>[];
      for (final char in line.characters) {
        final t = progress(
          widget.delay + _scale(widget.stagger, i++),
          widget.duration,
          curve: widget.curve,
        );
        letters.add(
          _rise(
            t: t,
            fontSize: fontSize,
            blur: widget.blur,
            child: Text(char, style: style),
          ),
        );
      }
      lines.add(Row(mainAxisSize: MainAxisSize.min, children: letters));
    }
    return Semantics(
      label: widget.semanticsLabel ?? widget.text.replaceAll('|', ' '),
      child: ExcludeSemantics(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: _crossAlignment(widget.textAlign, direction),
          children: lines,
        ),
      ),
    );
  }
}

/// A child that fades in while rising [distance] design units.
class RevealUp extends StatefulWidget {
  /// Creates a rise-in.
  const RevealUp({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.duration = const Duration(milliseconds: 700),
    this.distance = 22,
    this.curve = WrappedCurves.ease,
  });

  /// The widget to reveal.
  final Widget child;

  /// Time before it moves.
  final Duration delay;

  /// How long it takes.
  final Duration duration;

  /// How far below its place it starts.
  final double distance;

  /// Easing.
  final Curve curve;

  @override
  State<RevealUp> createState() => _RevealUpState();
}

class _RevealUpState extends WrappedMotionState<RevealUp> {
  @override
  double? get settlesAt =>
      (widget.delay + widget.duration).inMicroseconds /
      Duration.microsecondsPerSecond;

  @override
  Widget buildMotion(BuildContext context) {
    final t = progress(widget.delay, widget.duration, curve: widget.curve);
    if (t >= 1) return widget.child;
    return Opacity(
      opacity: t.clamp(0.0, 1.0),
      child: Transform.translate(
        offset: Offset(0, widget.distance * (1 - t)),
        child: widget.child,
      ),
    );
  }
}

/// A child that fades in while sliding in from the side.
///
/// It comes from the leading side: the left for left-to-right text, the
/// right for right-to-left.
class RevealSlide extends StatefulWidget {
  /// Creates a slide-in.
  const RevealSlide({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.duration = const Duration(milliseconds: 750),
    this.distance = 46,
    this.curve = WrappedCurves.ease,
  });

  /// The widget to reveal.
  final Widget child;

  /// Time before it moves.
  final Duration delay;

  /// How long it takes.
  final Duration duration;

  /// How far from its place it starts, towards the leading side.
  final double distance;

  /// Easing.
  final Curve curve;

  @override
  State<RevealSlide> createState() => _RevealSlideState();
}

class _RevealSlideState extends WrappedMotionState<RevealSlide> {
  @override
  double? get settlesAt =>
      (widget.delay + widget.duration).inMicroseconds /
      Duration.microsecondsPerSecond;

  @override
  Widget buildMotion(BuildContext context) {
    final t = progress(widget.delay, widget.duration, curve: widget.curve);
    if (t >= 1) return widget.child;
    final sign = Directionality.of(context) == TextDirection.rtl ? 1 : -1;
    return Opacity(
      opacity: t.clamp(0.0, 1.0),
      child: Transform.translate(
        offset: Offset(sign * widget.distance * (1 - t), 0),
        child: widget.child,
      ),
    );
  }
}

/// A child that pops in: growing from small, overshooting, then settling.
class RevealPop extends StatefulWidget {
  /// Creates a pop-in.
  const RevealPop({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.duration = const Duration(milliseconds: 600),
    this.overshoot = 1.14,
    this.alignment = Alignment.center,
  });

  /// The widget to reveal.
  final Widget child;

  /// Time before it moves.
  final Duration delay;

  /// How long it takes.
  final Duration duration;

  /// The largest scale, reached two thirds of the way.
  final double overshoot;

  /// The point it grows from.
  final AlignmentGeometry alignment;

  @override
  State<RevealPop> createState() => _RevealPopState();
}

class _RevealPopState extends WrappedMotionState<RevealPop> {
  @override
  double? get settlesAt =>
      (widget.delay + widget.duration).inMicroseconds /
      Duration.microsecondsPerSecond;

  @override
  Widget buildMotion(BuildContext context) {
    final t = progress(widget.delay, widget.duration);
    if (t >= 1) return widget.child;
    double scale;
    double opacity;
    if (t < 0.65) {
      final u = WrappedCurves.ease.transform(t / 0.65);
      scale = 0.2 + (widget.overshoot - 0.2) * u;
      opacity = u;
    } else {
      final u = WrappedCurves.ease.transform((t - 0.65) / 0.35);
      scale = widget.overshoot + (1 - widget.overshoot) * u;
      opacity = 1;
    }
    return Opacity(
      opacity: opacity.clamp(0.0, 1.0),
      child: Transform.scale(
        scale: scale,
        alignment: widget.alignment.resolve(Directionality.of(context)),
        child: widget.child,
      ),
    );
  }
}
