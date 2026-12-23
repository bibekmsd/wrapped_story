import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// The segmented bars at the top of a story: past slides full, the current
/// one filling, later ones empty.
///
/// It repaints from [progress] every frame without rebuilding. Screen
/// readers skip it; slides announce their position themselves.
class WrappedProgressBars extends StatelessWidget {
  /// Creates progress bars.
  const WrappedProgressBars({
    super.key,
    required this.count,
    required this.index,
    required this.progress,
    this.trackColor = const Color(0x4DFFFFFF),
    this.fillColor = const Color(0xFFFFFFFF),
    this.height = 5,
    this.gap = 4,
    this.radius = 3,
  }) : assert(count >= 0);

  /// Number of slides.
  final int count;

  /// Index of the current slide.
  final int index;

  /// Fill of the current slide's bar, 0..1.
  final ValueListenable<double> progress;

  /// Colour of the unfilled bars.
  final Color trackColor;

  /// Colour of the filled part.
  final Color fillColor;

  /// Height of each bar.
  final double height;

  /// Space between bars.
  final double gap;

  /// Corner radius of each bar.
  final double radius;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: RepaintBoundary(
        child: CustomPaint(
          size: Size(double.infinity, height),
          painter: _BarsPainter(
            count: count,
            index: index,
            progress: progress,
            trackColor: trackColor,
            fillColor: fillColor,
            gap: gap,
            radius: radius,
            rtl: Directionality.of(context) == TextDirection.rtl,
          ),
        ),
      ),
    );
  }
}

class _BarsPainter extends CustomPainter {
  _BarsPainter({
    required this.count,
    required this.index,
    required this.progress,
    required this.trackColor,
    required this.fillColor,
    required this.gap,
    required this.radius,
    required this.rtl,
  }) : super(repaint: progress);

  final int count;
  final int index;
  final ValueListenable<double> progress;
  final Color trackColor;
  final Color fillColor;
  final double gap;
  final double radius;
  final bool rtl;

  @override
  void paint(Canvas canvas, Size size) {
    if (count == 0) return;
    final width = (size.width - gap * (count - 1)) / count;
    if (width <= 0) return;
    final track = Paint()..color = trackColor;
    final fill = Paint()..color = fillColor;
    final r = Radius.circular(radius);
    for (var i = 0; i < count; i++) {
      final slot = rtl ? count - 1 - i : i;
      final left = slot * (width + gap);
      final bar = Rect.fromLTWH(left, 0, width, size.height);
      canvas.drawRRect(RRect.fromRectAndRadius(bar, r), track);
      final f = i < index
          ? 1.0
          : i == index
          ? progress.value.clamp(0.0, 1.0)
          : 0.0;
      if (f <= 0) continue;
      final filled = rtl
          ? Rect.fromLTRB(bar.right - width * f, 0, bar.right, size.height)
          : Rect.fromLTWH(left, 0, width * f, size.height);
      canvas
        ..save()
        ..clipRRect(RRect.fromRectAndRadius(bar, r))
        ..drawRRect(RRect.fromRectAndRadius(filled, r), fill)
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_BarsPainter old) =>
      old.count != count ||
      old.index != index ||
      old.progress != progress ||
      old.trackColor != trackColor ||
      old.fillColor != fillColor ||
      old.gap != gap ||
      old.radius != radius ||
      old.rtl != rtl;
}
