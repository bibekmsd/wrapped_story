import 'package:flutter/widgets.dart';

import '../adapters/wrapped_video_adapter.dart';
import '../controller/wrapped_controller.dart';
import '../models/wrapped_slide.dart';
import '../models/wrapped_theme.dart';

/// A slide's own pause-aware time.
///
/// It starts at zero each time the slide becomes active, runs only while
/// the story plays, and freezes while the viewer holds the screen, the
/// overview grid is open or the app is in the background. Every entrance
/// animation in a slide is a function of [elapsed], so they all stop and
/// resume together.
///
/// Listen to it to drive your own animations in step with the story.
abstract interface class WrappedClock implements Listenable {
  /// Time the slide has been playing.
  Duration get elapsed;

  /// [elapsed] in seconds.
  double get seconds;
}

/// What a slide's builders and widgets know about the slide and the story
/// around it. Read it with `WrappedSlideScope.of(context)`.
///
/// It notifies its listeners when [isActive], [isPaused], [isMuted] or
/// [duration] change; listen to [clock] for time.
abstract interface class WrappedSlideContext implements Listenable {
  /// The slide's index in the story.
  int get index;

  /// The number of slides in the story.
  int get count;

  /// The slide.
  WrappedSlide get slide;

  /// The slide's `WrappedSlide.id`.
  String get id;

  /// The story's controller.
  WrappedController get controller;

  /// The slide's pause-aware time.
  WrappedClock get clock;

  /// Whether this is the current slide. `false` while it animates out.
  bool get isActive;

  /// Whether the story is paused.
  bool get isPaused;

  /// Whether the slide is current and the story is playing: media should
  /// play exactly while this is `true`.
  bool get isPlaying;

  /// Whether the story is muted.
  bool get isMuted;

  /// Whether animations should be skipped, following the platform's reduce
  /// motion setting.
  bool get reduceMotion;

  /// The slide's length, or `null` for a manual slide. For
  /// `WrappedDuration.matchVideo` it changes once a video reports its
  /// length.
  Duration? get duration;

  /// Whether any media in the slide is buffering. The progress bar waits
  /// while it is.
  bool get isBuffering;

  /// Reports whether the media [source] (any object, usually a widget's
  /// state) is buffering. Use it in your own media widgets so the story
  /// waits for them.
  void reportBuffering(Object source, bool buffering);

  /// Reports the length of the media [source], for
  /// `WrappedDuration.matchVideo`. Pass `null` for an unknown length.
  void reportMediaDuration(Object source, Duration? duration);

  /// Forgets everything [source] reported. Call it when the media widget is
  /// disposed.
  void removeMedia(Object source);
}

/// Gives a slide's subtree its [WrappedSlideContext].
class WrappedSlideScope extends InheritedWidget {
  /// Creates a slide scope.
  const WrappedSlideScope({
    super.key,
    required this.slide,
    required super.child,
  });

  /// The slide's context.
  final WrappedSlideContext slide;

  /// The context of the slide around [context], or `null` outside a story.
  static WrappedSlideContext? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<WrappedSlideScope>()?.slide;

  /// The context of the slide around [context].
  static WrappedSlideContext of(BuildContext context) {
    final slide = maybeOf(context);
    assert(slide != null, 'No WrappedSlideScope found in context.');
    return slide!;
  }

  @override
  bool updateShouldNotify(WrappedSlideScope oldWidget) =>
      oldWidget.slide != slide;
}

/// Gives a story's subtree its theme, controller and media adapters.
class WrappedStoryScope extends InheritedWidget {
  /// Creates a story scope.
  const WrappedStoryScope({
    super.key,
    required this.theme,
    required this.controller,
    required this.reduceMotion,
    this.videoAdapter,
    required super.child,
  });

  /// The story's theme.
  final WrappedTheme theme;

  /// The story's controller.
  final WrappedController controller;

  /// Whether animations should be skipped.
  final bool reduceMotion;

  /// Creates players for `WrappedVideo` and video backgrounds.
  final WrappedVideoAdapter? videoAdapter;

  /// The story scope around [context], or `null` outside a story.
  static WrappedStoryScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<WrappedStoryScope>();

  @override
  bool updateShouldNotify(WrappedStoryScope oldWidget) =>
      oldWidget.theme != theme ||
      oldWidget.controller != controller ||
      oldWidget.reduceMotion != reduceMotion ||
      oldWidget.videoAdapter != videoAdapter;
}

/// The story's implementation of [WrappedClock]. Not exported.
class SlideClock extends ChangeNotifier implements WrappedClock {
  Duration _elapsed = Duration.zero;

  @override
  Duration get elapsed => _elapsed;

  @override
  double get seconds =>
      _elapsed.inMicroseconds / Duration.microsecondsPerSecond;

  /// Moves the clock forward by [dt].
  void advance(Duration dt) {
    if (dt <= Duration.zero) return;
    _elapsed += dt;
    notifyListeners();
  }

  /// Sets the clock to [elapsed].
  void jump(Duration elapsed) {
    if (elapsed == _elapsed) return;
    _elapsed = elapsed;
    notifyListeners();
  }
}

/// The story's implementation of [WrappedSlideContext]. Not exported.
class SlideRuntime extends ChangeNotifier implements WrappedSlideContext {
  /// Creates the runtime state of slide [index].
  SlideRuntime({
    required this.index,
    required this.count,
    required this.slide,
    required this.controller,
    required bool reduceMotion,
  }) : _reduceMotion = reduceMotion,
       cues = [...slide.cues]..sort((a, b) => a.at.compareTo(b.at));

  @override
  final int index;

  /// The number of slides; updated when the story's slides change.
  @override
  int count;

  /// The slide; updated when the story is rebuilt with an equal slide.
  @override
  WrappedSlide slide;

  /// The slide's cues, in time order.
  final List<WrappedCue> cues;

  @override
  final WrappedController controller;

  @override
  final SlideClock clock = SlideClock();

  /// Time the progress bar has counted: like [clock], but it also waits
  /// while media buffers.
  Duration progressElapsed = Duration.zero;

  /// Wall time since the slide became active, pauses included.
  Duration dwell = Duration.zero;

  /// How far the slide has animated out, 0..1, while it is leaving.
  final ValueNotifier<double> exit = ValueNotifier<double>(0);

  /// Whether the slide left backwards (to an earlier slide).
  bool exitBackwards = false;

  /// Index of the next cue to fire.
  int nextCue = 0;

  /// Content height divided by the design height, for the glow and
  /// confetti. Reported by the content's size.
  double contentExtent = 0.6;

  final Map<Object, bool> _buffering = {};
  final Map<Object, Duration?> _mediaDurations = {};
  bool _active = true;
  bool _paused = false;
  bool _reduceMotion;

  @override
  String get id => slide.id;

  @override
  bool get isActive => _active;

  @override
  bool get isPaused => _paused;

  @override
  bool get isPlaying => _active && !_paused;

  @override
  bool get isMuted => controller.isMuted;

  @override
  bool get reduceMotion => _reduceMotion;

  @override
  bool get isBuffering => _buffering.values.any((b) => b);

  /// The longest media length reported so far.
  Duration? get mediaDuration {
    Duration? longest;
    for (final d in _mediaDurations.values) {
      if (d != null && (longest == null || d > longest)) longest = d;
    }
    return longest;
  }

  @override
  Duration? get duration => slide.duration.resolve(mediaDuration);

  /// Progress bar fill, 0..1.
  double get progress {
    final total = duration;
    if (total == null) return 1;
    if (total <= Duration.zero) return 1;
    return (progressElapsed.inMicroseconds / total.inMicroseconds).clamp(
      0.0,
      1.0,
    );
  }

  /// Updates the state the story view owns, notifying if it changed.
  void update({bool? active, bool? paused, bool? reduceMotion}) {
    var changed = false;
    if (active != null && active != _active) {
      _active = active;
      changed = true;
    }
    if (paused != null && paused != _paused) {
      _paused = paused;
      changed = true;
    }
    if (reduceMotion != null && reduceMotion != _reduceMotion) {
      _reduceMotion = reduceMotion;
      changed = true;
    }
    if (changed) notifyListeners();
  }

  /// Tells listeners that [isMuted] changed.
  void mutedChanged() => _notify();

  @override
  void reportBuffering(Object source, bool buffering) {
    if (_buffering[source] == buffering) return;
    _buffering[source] = buffering;
  }

  @override
  void reportMediaDuration(Object source, Duration? duration) {
    if (_mediaDurations.containsKey(source) &&
        _mediaDurations[source] == duration) {
      return;
    }
    final before = this.duration;
    _mediaDurations[source] = duration;
    if (this.duration != before) _notify();
  }

  @override
  void removeMedia(Object source) {
    _buffering.remove(source);
    if (_mediaDurations.containsKey(source)) {
      final before = duration;
      _mediaDurations.remove(source);
      if (duration != before) _notify();
    }
  }

  bool _disposed = false;

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    clock.dispose();
    exit.dispose();
    super.dispose();
  }
}
