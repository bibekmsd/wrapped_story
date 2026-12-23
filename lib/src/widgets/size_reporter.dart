import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

/// Reports the size of [child] after layout, whenever it changes.
///
/// A story uses it to measure each slide's content, so the glow hugs the
/// edges and confetti steps back exactly where the text is.
///
/// [onSize] is called after the frame, so it may call `setState`.
class SizeReporter extends SingleChildRenderObjectWidget {
  /// Creates a size reporter.
  const SizeReporter({super.key, required this.onSize, super.child});

  /// Called with the child's new size.
  final ValueChanged<Size> onSize;

  @override
  RenderSizeReporter createRenderObject(BuildContext context) =>
      RenderSizeReporter(onSize);

  @override
  void updateRenderObject(
    BuildContext context,
    RenderSizeReporter renderObject,
  ) {
    renderObject.onSize = onSize;
  }
}

/// Render object of [SizeReporter].
class RenderSizeReporter extends RenderProxyBox {
  /// Creates the render object.
  RenderSizeReporter(this.onSize);

  /// Called with the child's new size.
  ValueChanged<Size> onSize;

  Size? _reported;

  @override
  void performLayout() {
    super.performLayout();
    final current = size;
    if (current == _reported) return;
    _reported = current;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (attached && _reported == current) onSize(current);
    });
  }
}
