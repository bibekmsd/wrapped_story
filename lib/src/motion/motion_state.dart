import 'dart:async';

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import '../widgets/wrapped_scope.dart';

/// Easing curves used by the motion kit.
abstract final class WrappedCurves {
  /// The story's main easing, `cubic-bezier(.2, .8, .2, 1)`: fast out of
  /// the gate, long soft landing.
  static const Curve ease = Cubic(0.2, 0.8, 0.2, 1);

  /// The slot-machine reel's easing, with a tiny overshoot.
  static const Curve reel = Cubic(0.15, 0.9, 0.25, 1.02);
}

/// Base state for widgets animated by a story's pause-aware clock.
///
/// Inside a slide, [seconds] is the slide's `WrappedClock`, so the widget
/// freezes when the story pauses and starts over when the slide is shown
/// again. Outside a story, the widget runs its own ticker from when it is
/// first built.
///
/// With reduce motion on, [progress] returns 1 and [loop] returns 0, so
/// every widget shows its final, still state.
///
/// Subclasses implement [buildMotion] and [settlesAt]; the state stops
/// rebuilding once the animation has settled.
abstract class WrappedMotionState<T extends StatefulWidget> extends State<T>
    with SingleTickerProviderStateMixin<T> {
  WrappedClock? _clock;
  WrappedSlideContext? _slide;
  Ticker? _ticker;
  Duration _local = Duration.zero;
  bool _reduceMotion = false;
  double _builtAt = -1;

  /// Seconds since the animation started.
  double get seconds =>
      _clock?.seconds ?? _local.inMicroseconds / Duration.microsecondsPerSecond;

  /// Whether animations are skipped.
  bool get reduceMotion => _reduceMotion;

  /// Seconds after which the widget no longer changes, or `null` if it
  /// loops forever.
  double? get settlesAt;

  /// Builds the widget for the current time.
  Widget buildMotion(BuildContext context);

  /// Progress 0..1 of an animation that starts after [delay] and lasts
  /// [duration], eased by [curve]. Always 1 with reduce motion on.
  double progress(
    Duration delay,
    Duration duration, {
    Curve curve = Curves.linear,
  }) {
    if (_reduceMotion) return 1;
    final length = duration.inMicroseconds / Duration.microsecondsPerSecond;
    final start = delay.inMicroseconds / Duration.microsecondsPerSecond;
    if (length <= 0) return seconds >= start ? 1 : 0;
    final t = ((seconds - start) / length).clamp(0.0, 1.0);
    return curve.transform(t);
  }

  /// Phase 0..1 of a loop of [period] that starts after [delay]; 0 before
  /// it starts and with reduce motion on.
  double loop(Duration period, {Duration delay = Duration.zero}) {
    if (_reduceMotion) return 0;
    final p = period.inMicroseconds / Duration.microsecondsPerSecond;
    final s = seconds - delay.inMicroseconds / Duration.microsecondsPerSecond;
    if (p <= 0 || s <= 0) return 0;
    return (s / p) % 1;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final slide = WrappedSlideScope.maybeOf(context);
    if (!identical(slide, _slide)) {
      _slide?.removeListener(_onSlideChanged);
      _slide = slide;
      _slide?.addListener(_onSlideChanged);
    }
    final clock = slide?.clock;
    if (!identical(clock, _clock)) {
      _clock?.removeListener(_onTick);
      _clock = clock;
      _clock?.addListener(_onTick);
    }
    _readReduceMotion();
    _updateTicker();
  }

  void _readReduceMotion() {
    _reduceMotion =
        _slide?.reduceMotion ??
        WrappedStoryScope.maybeOf(context)?.reduceMotion ??
        MediaQuery.maybeDisableAnimationsOf(context) ??
        false;
  }

  void _onSlideChanged() {
    if (!mounted) return;
    final before = _reduceMotion;
    _readReduceMotion();
    if (before != _reduceMotion) setState(() {});
  }

  bool get _settled {
    final end = settlesAt;
    if (_reduceMotion) return _builtAt >= 0;
    return end != null && _builtAt >= end && seconds >= end;
  }

  void _onTick() {
    if (!mounted || _settled) return;
    setState(() {});
  }

  void _updateTicker() {
    final needsTicker = _clock == null && !_reduceMotion;
    if (needsTicker && _ticker == null) {
      _ticker = createTicker((elapsed) {
        _local = elapsed;
        if (_settled) {
          _ticker?.stop();
          return;
        }
        if (mounted) setState(() {});
      });
      unawaited(_ticker!.start());
    } else if (!needsTicker && _ticker != null) {
      _ticker!.dispose();
      _ticker = null;
    }
  }

  @override
  void dispose() {
    _clock?.removeListener(_onTick);
    _slide?.removeListener(_onSlideChanged);
    _ticker?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _builtAt = _reduceMotion ? double.maxFinite : seconds;
    return buildMotion(context);
  }
}
