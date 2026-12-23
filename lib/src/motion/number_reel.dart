import 'dart:math' as math;

import 'package:flutter/rendering.dart' show OverflowBoxFit;
import 'package:flutter/widgets.dart';

import 'motion_state.dart';

/// A number that rolls into place like a slot machine, each digit on its
/// own reel.
///
/// ```dart
/// DigitReel(value: 7, style: theme.headingStyle(94))
/// DigitReel(value: 2027, stagger: Duration(milliseconds: 120))
/// ```
///
/// Each reel spins through [spins] full turns before landing, the leftmost
/// first. Screen readers read the final number.
class DigitReel extends StatefulWidget {
  /// Creates a digit reel.
  const DigitReel({
    super.key,
    required this.value,
    this.style,
    this.delay = Duration.zero,
    this.duration = const Duration(milliseconds: 1500),
    this.stagger = const Duration(milliseconds: 90),
    this.spins = 1,
    this.minDigits = 1,
    this.lineHeight = 0.96,
    this.curve = WrappedCurves.reel,
  }) : assert(value >= 0),
       assert(spins >= 0),
       assert(minDigits >= 1);

  /// The number shown when the reels stop. Not negative.
  final int value;

  /// The text style, merged over the surrounding `DefaultTextStyle`.
  final TextStyle? style;

  /// Time before the first reel moves.
  final Duration delay;

  /// How long each reel spins.
  final Duration duration;

  /// Time between one reel and the next.
  final Duration stagger;

  /// Full turns before landing.
  final int spins;

  /// Pads the number with leading zeros to this many digits.
  final int minDigits;

  /// Height of each digit's window, as a multiple of the font size.
  final double lineHeight;

  /// Easing of each reel.
  final Curve curve;

  List<int> get _digits => value
      .toString()
      .padLeft(minDigits, '0')
      .split('')
      .map(int.parse)
      .toList();

  /// When the last reel stops.
  Duration get totalDuration =>
      delay + stagger * math.max(0, _digits.length - 1) + duration;

  @override
  State<DigitReel> createState() => _DigitReelState();
}

class _DigitReelState extends WrappedMotionState<DigitReel> {
  @override
  double? get settlesAt =>
      widget.totalDuration.inMicroseconds / Duration.microsecondsPerSecond;

  @override
  Widget buildMotion(BuildContext context) {
    final style = DefaultTextStyle.of(context).style.merge(widget.style);
    final fontSize = style.fontSize ?? 16;
    final cell = fontSize * widget.lineHeight;
    final digitStyle = style.copyWith(height: 1);
    final digits = widget._digits;
    final reels = <Widget>[];
    for (var i = 0; i < digits.length; i++) {
      final d = digits[i];
      final target = widget.spins * 10 + d;
      final t = progress(
        widget.delay + widget.stagger * i,
        widget.duration,
        curve: widget.curve,
      );
      final cells = <Widget>[
        for (var n = 0; n <= target + 1; n++)
          SizedBox(
            height: cell,
            child: Center(child: Text('${n % 10}', style: digitStyle)),
          ),
      ];
      reels.add(
        ClipRect(
          child: SizedBox(
            height: cell,
            child: OverflowBox(
              alignment: Alignment.topCenter,
              fit: OverflowBoxFit.deferToChild,
              minHeight: 0,
              maxHeight: double.infinity,
              child: Transform.translate(
                offset: Offset(0, -target * t * cell),
                child: Column(mainAxisSize: MainAxisSize.min, children: cells),
              ),
            ),
          ),
        ),
      );
    }
    return Semantics(
      label: '${widget.value}',
      child: ExcludeSemantics(
        child: Row(mainAxisSize: MainAxisSize.min, children: reels),
      ),
    );
  }
}

/// Formats a number for [AnimatedCountUp].
typedef CountUpFormatter = String Function(num value);

/// A number that counts up from [from] to [value], fast at first and
/// slowing as it lands.
///
/// ```dart
/// AnimatedCountUp(value: 48210, style: theme.headingStyle(72))
/// AnimatedCountUp(value: 21, format: (v) => '${v.round()}%')
/// ```
///
/// Screen readers read the final number.
class AnimatedCountUp extends StatefulWidget {
  /// Creates a count-up.
  const AnimatedCountUp({
    super.key,
    required this.value,
    this.from = 0,
    this.style,
    this.textAlign,
    this.delay = Duration.zero,
    this.duration = const Duration(milliseconds: 1500),
    this.curve = Curves.easeOutQuad,
    this.fractionDigits = 0,
    this.groupSeparator = ',',
    this.prefix = '',
    this.suffix = '',
    this.format,
  }) : assert(fractionDigits >= 0);

  /// The number it lands on.
  final num value;

  /// The number it starts from.
  final num from;

  /// The text style.
  final TextStyle? style;

  /// How the text is aligned.
  final TextAlign? textAlign;

  /// Time before it starts counting.
  final Duration delay;

  /// How long it counts.
  final Duration duration;

  /// Easing of the count.
  final Curve curve;

  /// Digits after the decimal point.
  final int fractionDigits;

  /// Inserted between groups of three digits. Empty for none.
  final String groupSeparator;

  /// Shown before the number, such as `'$'`.
  final String prefix;

  /// Shown after the number, such as `'%'`.
  final String suffix;

  /// Formats the number instead of [fractionDigits], [groupSeparator],
  /// [prefix] and [suffix].
  final CountUpFormatter? format;

  /// Formats [v] as this widget shows it.
  String formatValue(num v) {
    final custom = format;
    if (custom != null) return custom(v);
    final fixed = v.abs().toStringAsFixed(fractionDigits);
    final parts = fixed.split('.');
    var whole = parts[0];
    if (groupSeparator.isNotEmpty) {
      final buffer = StringBuffer();
      for (var i = 0; i < whole.length; i++) {
        if (i > 0 && (whole.length - i) % 3 == 0) buffer.write(groupSeparator);
        buffer.write(whole[i]);
      }
      whole = buffer.toString();
    }
    final sign = v < 0 ? '-' : '';
    final fraction = parts.length > 1 ? '.${parts[1]}' : '';
    return '$prefix$sign$whole$fraction$suffix';
  }

  @override
  State<AnimatedCountUp> createState() => _AnimatedCountUpState();
}

class _AnimatedCountUpState extends WrappedMotionState<AnimatedCountUp> {
  @override
  double? get settlesAt =>
      (widget.delay + widget.duration).inMicroseconds /
      Duration.microsecondsPerSecond;

  @override
  Widget buildMotion(BuildContext context) {
    final t = progress(widget.delay, widget.duration, curve: widget.curve);
    final current = widget.from + (widget.value - widget.from) * t;
    final shown = t >= 1
        ? widget.value
        : (widget.fractionDigits == 0 ? current.floor() : current);
    return Semantics(
      label: widget.formatValue(widget.value),
      child: ExcludeSemantics(
        child: Text(
          widget.formatValue(shown),
          style: widget.style,
          textAlign: widget.textAlign,
        ),
      ),
    );
  }
}
