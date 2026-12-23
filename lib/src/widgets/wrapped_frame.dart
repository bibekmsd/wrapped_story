import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// How a [WrappedFrame] uses the space it is given.
enum WrappedFrameFit {
  /// A 9:16 card, centred and letterboxed. Corners are rounded unless the
  /// card fills the space, as on most phones.
  card,

  /// The whole space. Backgrounds fill it; the design grid is centred in
  /// it at the largest size that fits.
  fill,
}

/// The size and placement of a story's frame, computed by [WrappedFrame].
@immutable
class WrappedFrameGeometry {
  /// Creates a frame geometry.
  const WrappedFrameGeometry({
    required this.frame,
    required this.grid,
    required this.scale,
    required this.radius,
  });

  /// The frame, in the coordinates of the space it was placed in.
  final Rect frame;

  /// The design grid inside the frame, in the frame's coordinates.
  final Rect grid;

  /// Logical pixels per design unit.
  final double scale;

  /// Corner radius of the frame, in logical pixels.
  final double radius;
}

/// Places a story in the Instagram Story shape: a 9:16 frame holding a
/// [designSize] grid (405 × 720 by default) scaled to fit.
///
/// In landscape windows the frame sits inside [landscapePadding] with
/// rounded corners, like a phone on a desk. On phones it fills the width
/// edge to edge. [builder] receives the geometry and lays out the layers.
///
/// Used by `WrappedStoryView`; use it directly to show your own 9:16
/// content the same way.
class WrappedFrame extends StatelessWidget {
  /// Creates a frame.
  const WrappedFrame({
    super.key,
    required this.builder,
    this.designSize = const Size(405, 720),
    this.fit = WrappedFrameFit.card,
    this.cornerRadius = 18,
    this.landscapePadding = 20,
    this.backdropColor = const Color(0xFF0C0807),
    this.shadow = const [
      BoxShadow(
        color: Color(0xFF000000),
        blurRadius: 70,
        offset: Offset(0, 18),
      ),
    ],
  });

  /// Builds the frame's content, sized to the frame.
  final Widget Function(BuildContext context, WrappedFrameGeometry geometry)
  builder;

  /// The virtual grid content is designed on.
  final Size designSize;

  /// How the frame uses the space.
  final WrappedFrameFit fit;

  /// Corner radius of a letterboxed frame, in design units.
  final double cornerRadius;

  /// Space around the frame in landscape windows, in logical pixels.
  final double landscapePadding;

  /// Fill around a letterboxed frame.
  final Color backdropColor;

  /// Shadow under a letterboxed frame.
  final List<BoxShadow> shadow;

  /// Computes the frame for a space of [size].
  WrappedFrameGeometry layout(Size size) {
    final aspect = designSize.width / designSize.height;
    if (fit == WrappedFrameFit.fill) {
      final scale = math.min(
        size.width / designSize.width,
        size.height / designSize.height,
      );
      final grid = Size(designSize.width * scale, designSize.height * scale);
      return WrappedFrameGeometry(
        frame: Offset.zero & size,
        grid: Rect.fromLTWH(
          (size.width - grid.width) / 2,
          (size.height - grid.height) / 2,
          grid.width,
          grid.height,
        ),
        scale: scale,
        radius: 0,
      );
    }
    final pad = size.width > size.height ? landscapePadding : 0.0;
    final height = math.max(
      0.0,
      math.min(size.height - pad * 2, size.width / aspect),
    );
    final width = height * aspect;
    final scale = height / designSize.height;
    final rounded = width < size.width - 1 || height < size.height - 60;
    final frame = Rect.fromLTWH(
      ((size.width - width) / 2).roundToDouble(),
      ((size.height - height) / 2).roundToDouble(),
      width,
      height,
    );
    return WrappedFrameGeometry(
      frame: frame,
      grid: Offset.zero & frame.size,
      scale: scale,
      radius: rounded ? cornerRadius * scale : 0,
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        if (!size.isFinite) {
          throw FlutterError(
            'WrappedFrame needs a bounded size. Give the story a size, for '
            'example with SizedBox.expand or as the body of a page.',
          );
        }
        final g = layout(size);
        final radius = BorderRadius.circular(g.radius);
        return ColoredBox(
          color: backdropColor,
          child: Stack(
            children: [
              Positioned.fromRect(
                rect: g.frame,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: radius,
                    boxShadow: g.radius > 0 ? shadow : null,
                  ),
                  child: ClipRRect(
                    borderRadius: radius,
                    child: builder(context, g),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Lays [child] out on a design grid of [designSize] and scales it into
/// [rect], keeping hit testing exact.
class DesignGrid extends StatelessWidget {
  /// Creates a design grid.
  const DesignGrid({
    super.key,
    required this.rect,
    required this.designSize,
    required this.child,
  });

  /// Where the grid goes, in its parent's coordinates.
  final Rect rect;

  /// The grid's size in design units.
  final Size designSize;

  /// The content, laid out at [designSize].
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Positioned.fromRect(
      rect: rect,
      child: FittedBox(
        fit: BoxFit.fill,
        child: SizedBox.fromSize(size: designSize, child: child),
      ),
    );
  }
}
