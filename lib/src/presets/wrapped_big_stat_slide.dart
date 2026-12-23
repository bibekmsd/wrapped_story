import 'package:flutter/widgets.dart';

import '../models/wrapped_theme.dart';
import '../motion/number_reel.dart';
import '../motion/reveal_text.dart';

/// How [WrappedBigStatSlide] animates its number.
enum WrappedStatStyle {
  /// Counts up from zero, slowing as it lands.
  countUp,

  /// Rolls into place on slot-machine reels.
  reel,
}

/// Content for a slide built around one big number: "48,210 minutes".
///
/// ```dart
/// WrappedSlide(
///   id: 'minutes',
///   title: 'Minutes listened',
///   cues: const [WrappedCue.kick(Duration(milliseconds: 2200))],
///   builder: (context, slide) => const WrappedBigStatSlide(
///     eyebrow: 'YOUR YEAR IN MINUTES',
///     headline: 'You pressed play for',
///     value: 48210,
///     unit: 'minutes',
///     caption: 'That is 33 days of music.',
///   ),
/// )
/// ```
///
/// The eyebrow rises in, the headline reveals word by word, the number
/// counts up (or spins on reels) and the caption follows.
class WrappedBigStatSlide extends StatelessWidget {
  /// Creates a big-number slide.
  const WrappedBigStatSlide({
    super.key,
    required this.value,
    this.eyebrow,
    this.headline,
    this.unit,
    this.caption,
    this.style = WrappedStatStyle.countUp,
    this.prefix = '',
    this.suffix = '',
    this.valueSize = 96,
    this.valueColor,
    this.textAlign = TextAlign.center,
    this.delay = Duration.zero,
  });

  /// The number.
  final int value;

  /// A short line above the headline, such as "YOUR YEAR IN MINUTES".
  final String? eyebrow;

  /// The headline above the number. `|` breaks the line.
  final String? headline;

  /// A word after the number, such as "minutes".
  final String? unit;

  /// A line below the number.
  final String? caption;

  /// How the number animates.
  final WrappedStatStyle style;

  /// Shown before the number, such as `'$'`. Count-up only.
  final String prefix;

  /// Shown after the number, such as `'%'`. Count-up only.
  final String suffix;

  /// Font size of the number, in design units.
  final double valueSize;

  /// Colour of the number, or `null` for the theme's highlight colour.
  final Color? valueColor;

  /// How the lines are aligned.
  final TextAlign textAlign;

  /// Time before the first element moves.
  final Duration delay;

  @override
  Widget build(BuildContext context) {
    final theme = WrappedTheme.of(context);
    final color = valueColor ?? theme.highlightColor;
    final numberStyle = theme
        .headingStyle(valueSize, color: color)
        .copyWith(
          height: 1,
          shadows: [
            Shadow(color: color.withValues(alpha: 0.6), blurRadius: 18),
          ],
        );
    final start = textAlign == TextAlign.center
        ? CrossAxisAlignment.center
        : CrossAxisAlignment.start;
    const ms = Duration(milliseconds: 1);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: start,
      children: [
        if (eyebrow != null)
          RevealUp(
            delay: delay,
            child: Text(
              eyebrow!,
              style: theme.eyebrowStyle,
              textAlign: textAlign,
            ),
          ),
        if (headline != null) ...[
          const SizedBox(height: 8),
          RevealWordByWord(
            headline!,
            style: theme.headingStyle(36),
            textAlign: textAlign,
            delay: delay + ms * 200,
          ),
        ],
        const SizedBox(height: 18),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: switch (style) {
            WrappedStatStyle.countUp => AnimatedCountUp(
              value: value,
              prefix: prefix,
              suffix: suffix,
              style: numberStyle,
              delay: delay + ms * 900,
            ),
            WrappedStatStyle.reel => DigitReel(
              value: value,
              style: numberStyle,
              delay: delay + ms * 900,
            ),
          },
        ),
        if (unit != null)
          RevealUp(
            delay: delay + ms * 1600,
            child: Text(
              unit!,
              style: theme.headingStyle(30, color: theme.textColor),
              textAlign: textAlign,
            ),
          ),
        if (caption != null) ...[
          const SizedBox(height: 16),
          RevealUp(
            delay: delay + ms * 2300,
            child: Text(
              caption!,
              style: theme.bodyStyle.copyWith(
                color: theme.accentColor,
                fontWeight: FontWeight.w600,
              ),
              textAlign: textAlign,
            ),
          ),
        ],
      ],
    );
  }
}
