import 'package:flutter/widgets.dart';

import 'motion_state.dart';

/// A band of light that sweeps diagonally across [child] every [period],
/// like light catching a glossy card or button.
///
/// ```dart
/// DiagonalSheen(
///   borderRadius: BorderRadius.circular(25),
///   child: myButton,
/// )
/// ```
///
/// The sweep takes the first [sweep] share of each period, then rests. It
/// does not take taps. With reduce motion on, there is no sheen.
class DiagonalSheen extends StatefulWidget {
  /// Creates a sheen.
  const DiagonalSheen({
    super.key,
    required this.child,
    this.delay = const Duration(milliseconds: 1600),
    this.period = const Duration(milliseconds: 3600),
    this.sweep = 0.35,
    this.color = const Color(0x59FFFFFF),
    this.width = 0.38,
    this.borderRadius = BorderRadius.zero,
  }) : assert(sweep > 0 && sweep <= 1),
       assert(width > 0);

  /// The widget the light passes over.
  final Widget child;

  /// Time before the first sweep.
  final Duration delay;

  /// Time from one sweep to the next.
  final Duration period;

  /// Share of [period] the sweep takes.
  final double sweep;

  /// Colour at the middle of the band.
  final Color color;

  /// Width of the band as a share of the child's width.
  final double width;

  /// Clips the band to the child's rounded corners.
  final BorderRadius borderRadius;

  @override
  State<DiagonalSheen> createState() => _DiagonalSheenState();
}

class _DiagonalSheenState extends WrappedMotionState<DiagonalSheen> {
  @override
  double? get settlesAt => null;

  @override
  Widget buildMotion(BuildContext context) {
    if (reduceMotion) return widget.child;
    final phase = loop(widget.period, delay: widget.delay);
    final started =
        seconds * Duration.microsecondsPerSecond >= widget.delay.inMicroseconds;
    final t = Curves.easeInOut.transform(
      (phase / widget.sweep).clamp(0.0, 1.0),
    );
    // Passthrough keeps the child's layout exactly as without the sheen.
    return Stack(
      fit: StackFit.passthrough,
      children: [
        widget.child,
        if (started && phase < widget.sweep)
          Positioned.fill(
            child: IgnorePointer(
              child: ClipRRect(
                borderRadius: widget.borderRadius,
                child: CustomPaint(
                  painter: _SheenPainter(t, widget.color, widget.width),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _SheenPainter extends CustomPainter {
  _SheenPainter(this.t, this.color, this.width);

  final double t;
  final Color color;
  final double width;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width * width;
    // From -130% to 330% of the band's width, skewed by 18 degrees.
    final x = -1.3 * w + t * 4.6 * w;
    final band = Rect.fromLTWH(x, 0, w, size.height);
    canvas
      ..save()
      ..transform((Matrix4.identity()..setEntry(0, 1, -0.325)).storage)
      ..translate(size.height * 0.325, 0);
    canvas.drawRect(
      band,
      Paint()
        ..shader = LinearGradient(
          colors: [
            color.withValues(alpha: 0),
            color,
            color.withValues(alpha: 0),
          ],
        ).createShader(band),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_SheenPainter oldDelegate) =>
      oldDelegate.t != t ||
      oldDelegate.color != color ||
      oldDelegate.width != width;
}

/// Text filled with a moving metallic gradient, like a gleaming title.
///
/// ```dart
/// GleamText('Reality', style: theme.headingStyle(63))
/// ```
///
/// With reduce motion on, the gradient stands still.
class GleamText extends StatefulWidget {
  /// Creates gleaming text.
  const GleamText(
    this.text, {
    super.key,
    this.style,
    this.textAlign,
    this.colors = defaultColors,
    this.stops = defaultStops,
    this.delay = const Duration(seconds: 2),
    this.period = const Duration(seconds: 5),
  });

  /// Saffron, cream, coral and back to saffron.
  static const List<Color> defaultColors = [
    Color(0xFFFFB743),
    Color(0xFFFFB743),
    Color(0xFFFFF0C9),
    Color(0xFFFF8A5C),
    Color(0xFFFFB743),
  ];

  /// Where each of [defaultColors] sits.
  static const List<double> defaultStops = [0, 0.3, 0.45, 0.6, 1];

  /// The text.
  final String text;

  /// The text style. Its colour is replaced by the gradient.
  final TextStyle? style;

  /// How the text is aligned.
  final TextAlign? textAlign;

  /// Gradient colours, at least two. Make the first and last equal for a
  /// seamless loop.
  final List<Color> colors;

  /// Positions of [colors], or `null` to spread them evenly.
  final List<double>? stops;

  /// Time before the gradient starts moving.
  final Duration delay;

  /// Time for the gradient to travel one full width.
  final Duration period;

  @override
  State<GleamText> createState() => _GleamTextState();
}

class _GleamTextState extends WrappedMotionState<GleamText> {
  @override
  double? get settlesAt => null;

  @override
  Widget buildMotion(BuildContext context) {
    final phase = loop(widget.period, delay: widget.delay);
    return ShaderMask(
      blendMode: BlendMode.srcIn,
      shaderCallback: (bounds) {
        final span = bounds.width * 2.2;
        // Starts 60% in, like the original, then slides left.
        final x = -span * (0.6 * (1 - 1 / 2.2) + phase);
        return LinearGradient(
          colors: widget.colors,
          stops: widget.stops,
          tileMode: TileMode.repeated,
          transform: const GradientRotation(0.1745),
        ).createShader(Rect.fromLTWH(x, 0, span, bounds.height));
      },
      child: Text(
        widget.text,
        style: widget.style,
        textAlign: widget.textAlign,
      ),
    );
  }
}
