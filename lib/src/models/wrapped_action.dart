import 'package:flutter/foundation.dart';

/// Something the viewer asked for from inside a slide, such as "checkout"
/// or "open-mentor", sent to `WrappedStoryView.onAction`.
///
/// Slides send actions with `WrappedButton(action: 'checkout')` or
/// `WrappedController.emit`. The story itself never acts on them: connect
/// them to your shop, router or analytics.
@immutable
class WrappedAction {
  /// Creates an action.
  const WrappedAction({
    required this.name,
    required this.slideIndex,
    required this.slideId,
    this.payload,
  });

  /// The action's name, for example `'checkout'`.
  final String name;

  /// Index of the slide that sent the action.
  final int slideIndex;

  /// `WrappedSlide.id` of the slide that sent the action.
  final String slideId;

  /// Optional data sent with the action, such as a product id.
  final Object? payload;

  @override
  bool operator ==(Object other) =>
      other is WrappedAction &&
      other.name == name &&
      other.slideIndex == slideIndex &&
      other.slideId == slideId &&
      other.payload == payload;

  @override
  int get hashCode => Object.hash(name, slideIndex, slideId, payload);

  @override
  String toString() =>
      'WrappedAction($name, slide $slideIndex "$slideId"'
      '${payload == null ? '' : ', $payload'})';
}

/// Why the story moved to another slide. Reported by
/// `WrappedController.lastNavigation`, for analytics.
enum WrappedNavigationCause {
  /// The slide's time ran out.
  auto,

  /// A tap on the previous or next zone.
  tap,

  /// A horizontal swipe.
  swipe,

  /// The arrow keys.
  keyboard,

  /// A tile in the overview grid.
  grid,

  /// A call on `WrappedController` from your code, or a `WrappedButton`
  /// with `next: true`.
  programmatic,
}
