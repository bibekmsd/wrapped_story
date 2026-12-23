import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import 'motion_state.dart';

/// Draws [path] as a stroke, from its start to its end, like a pen tracing
/// a line drawing or a check mark.
///
/// The path is in [viewBox] coordinates (like an SVG `viewBox`) and is
/// scaled to the widget's size:
///
/// ```dart
/// AnimatedPathDraw(
///   path: Path()..moveTo(3, 13)..lineTo(9, 19)..lineTo(21, 5),
///   viewBox: const Size(24, 24),
///   color: const Color(0xFFFFFFFF),
///   delay: const Duration(milliseconds: 400),
/// )
/// ```
///
/// With reduce motion on, the whole path is drawn at once.
class AnimatedPathDraw extends StatefulWidget {
  /// Creates a path drawing.
  const AnimatedPathDraw({
    super.key,
    required this.path,
    required this.viewBox,
    this.color = const Color(0xFFFFFFFF),
    this.strokeWidth = 1.8,
    this.delay = Duration.zero,
    this.duration = const Duration(milliseconds: 2200),
    this.curve = Curves.easeOut,
    this.size,
    this.semanticsLabel,
  });

  /// The path to draw, in [viewBox] coordinates.
  final Path path;

  /// The coordinate space of [path].
  final Size viewBox;

  /// Stroke colour.
  final Color color;

  /// Stroke width, in [viewBox] units.
  final double strokeWidth;

  /// Time before drawing starts.
  final Duration delay;

  /// How long drawing takes.
  final Duration duration;

  /// Easing of the pen.
  final Curve curve;

  /// The widget's size, or `null` for [viewBox].
  final Size? size;

  /// Read by screen readers. `null` hides the drawing from them.
  final String? semanticsLabel;

  @override
  State<AnimatedPathDraw> createState() => _AnimatedPathDrawState();
}

class _AnimatedPathDrawState extends WrappedMotionState<AnimatedPathDraw> {
  @override
  double? get settlesAt =>
      (widget.delay + widget.duration).inMicroseconds /
      Duration.microsecondsPerSecond;

  @override
  Widget buildMotion(BuildContext context) {
    final t = progress(widget.delay, widget.duration, curve: widget.curve);
    final paint = CustomPaint(
      size: widget.size ?? widget.viewBox,
      painter: _PathPainter(
        widget.path,
        widget.viewBox,
        widget.color,
        widget.strokeWidth,
        t,
      ),
    );
    final label = widget.semanticsLabel;
    if (label == null) return ExcludeSemantics(child: paint);
    return Semantics(label: label, image: true, child: paint);
  }
}

class _PathPainter extends CustomPainter {
  _PathPainter(this.path, this.viewBox, this.color, this.strokeWidth, this.t);

  final Path path;
  final Size viewBox;
  final Color color;
  final double strokeWidth;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0 || viewBox.isEmpty) return;
    canvas
      ..save()
      ..scale(size.width / viewBox.width, size.height / viewBox.height);
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    if (t >= 1) {
      canvas.drawPath(path, stroke);
    } else {
      final metrics = path.computeMetrics().toList();
      final total = metrics.fold<double>(0, (sum, m) => sum + m.length);
      // Every contour is drawn at the same pace, like SVG pathLength="1".
      final partial = Path();
      for (final ui.PathMetric m in metrics) {
        if (total <= 0) break;
        partial.addPath(m.extractPath(0, m.length * t), Offset.zero);
      }
      canvas.drawPath(partial, stroke);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_PathPainter oldDelegate) =>
      oldDelegate.t != t ||
      oldDelegate.path != path ||
      oldDelegate.color != color ||
      oldDelegate.strokeWidth != strokeWidth ||
      oldDelegate.viewBox != viewBox;
}
