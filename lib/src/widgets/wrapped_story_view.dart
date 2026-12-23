import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../adapters/wrapped_audio_adapter.dart';
import '../adapters/wrapped_video_adapter.dart';
import '../controller/wrapped_controller.dart';
import '../effects/particle_layer.dart';
import '../effects/topo_glow_background.dart';
import '../models/wrapped_action.dart';
import '../models/wrapped_media.dart';
import '../models/wrapped_slide.dart';
import '../models/wrapped_theme.dart';
import 'size_reporter.dart';
import 'wrapped_chrome.dart';
import 'wrapped_frame.dart';
import 'wrapped_media_view.dart';
import 'wrapped_progress_bars.dart';
import 'wrapped_scope.dart';

/// Called when a slide becomes current.
typedef WrappedSlideViewedCallback = void Function(int index, String id);

/// Called when the story moves on from a slide, with the slide now current
/// and how long the viewer stayed on the previous one (pauses included).
typedef WrappedSlideChangedCallback =
    void Function(int index, String id, Duration previousDwell);

/// Called when the story is closed before the last slide was finished.
typedef WrappedDroppedOffCallback = void Function(int lastIndex, String id);

/// Draws the story while it is dragged down to close. [offset] is how far it
/// has been pulled, in logical pixels, and [progress] the same as a share of
/// the view's height, from 0 to 1. Return [child] moved, scaled, faded or
/// clipped however you like.
typedef WrappedDismissTransitionBuilder =
    Widget Function(
      BuildContext context,
      double offset,
      double progress,
      Widget child,
    );

/// Called when the viewer presses a share button.
typedef WrappedShareCallback =
    void Function(WrappedSlide slide, WrappedController controller);

/// A cinematic tap-through story, like a year-in-review recap or an
/// Instagram story.
///
/// ```dart
/// WrappedStoryView(
///   slides: [
///     WrappedSlide(
///       id: 'intro',
///       title: 'Your year',
///       builder: (context, slide) => RevealWordByWord(
///         'This was | your year',
///         style: WrappedTheme.of(context).headingStyle(44),
///       ),
///     ),
///   ],
///   onCompleted: () => Navigator.of(context).pop(),
/// )
/// ```
///
/// The viewer taps the right of the frame to go on and the left to go back
/// (mirrored for right-to-left text), swipes sideways, or uses the arrow
/// keys. Pressing and holding, or Space, pauses everything at once:
/// progress, the glow, dust, confetti, entrance animations, video and
/// soundtrack all follow one ticker. The story also pauses while the app is
/// in the background and while the overview grid is open.
///
/// The view fills the space it is given and shows the story in a 9:16 frame
/// (see [fit]). It needs a `Directionality` and `MediaQuery` above it, as
/// any `WidgetsApp`, `MaterialApp` or `CupertinoApp` provides. Because it
/// animates continuously, `pumpAndSettle` never settles in widget tests:
/// use `pump` with a duration.
class WrappedStoryView extends StatefulWidget {
  /// Creates a story.
  const WrappedStoryView({
    super.key,
    required this.slides,
    this.controller,
    this.theme = const WrappedTheme(),
    this.fit = WrappedFrameFit.card,
    this.videoAdapter,
    this.audioAdapter,
    this.useShader = true,
    this.respectReducedMotion = true,
    this.autofocus = true,
    this.focusNode,
    this.onSlideViewed,
    this.onSlideChanged,
    this.onCompleted,
    this.onDroppedOff,
    this.onAction,
    this.onShare,
    this.onDismissed,
    this.dismissTransitionBuilder,
    this.shareButtonBuilder,
    this.footerBuilder,
  }) : assert(slides.length > 0, 'A story needs at least one slide.');

  /// The slides, in order.
  final List<WrappedSlide> slides;

  /// Drives the story from your code. `null` creates one internally.
  final WrappedController? controller;

  /// Colours, text styles, controls, gestures and labels.
  final WrappedTheme theme;

  /// Whether the story is a letterboxed 9:16 card or fills the space.
  final WrappedFrameFit fit;

  /// Creates video players for video backgrounds and `WrappedVideo`, such
  /// as `VideoPlayerWrappedAdapter` from `wrapped_story_video`.
  final WrappedVideoAdapter? videoAdapter;

  /// Plays a soundtrack in step with the story.
  final WrappedAudioAdapter? audioAdapter;

  /// Whether the glow uses its fragment shader. `false` paints the
  /// gradient fallback.
  final bool useShader;

  /// Whether the platform's reduce motion setting
  /// (`MediaQuery.disableAnimations`) skips animations: the glow shows a
  /// still frame, text and numbers appear at once and no confetti flies.
  final bool respectReducedMotion;

  /// Whether the story takes keyboard focus when shown, so the arrow keys
  /// and Space work at once.
  final bool autofocus;

  /// The story's focus node, or `null` for its own.
  final FocusNode? focusNode;

  /// Called when a slide becomes current, including the first one.
  final WrappedSlideViewedCallback? onSlideViewed;

  /// Called when the story moves from one slide to another.
  final WrappedSlideChangedCallback? onSlideChanged;

  /// Called once when the viewer finishes the last slide.
  final VoidCallback? onCompleted;

  /// Called when the story is removed before it was completed.
  final WrappedDroppedOffCallback? onDroppedOff;

  /// Called with actions sent by slides, such as `WrappedButton.action`.
  final ValueChanged<WrappedAction>? onAction;

  /// Called when the viewer presses a share button. Use
  /// `controller.captureCurrentSlide()` to share an image. Without it, the
  /// share button shows `WrappedLabels.shareUnavailable`.
  final WrappedShareCallback? onShare;

  /// Called when the viewer drags the story down to close it. Close the
  /// story here, usually with `Navigator.pop`. Swiping down does nothing
  /// without it, or with `WrappedGestureConfig.enableSwipeToDismiss` off.
  ///
  /// While dragged, the story pauses and hides its controls, as when held.
  /// A drag let go short of `WrappedGestureConfig.dismissThreshold` springs
  /// back and plays on.
  final VoidCallback? onDismissed;

  /// Draws the story while it is dragged down, in place of the built-in
  /// `WrappedGestureConfig.dismissStyle`.
  ///
  /// It is called at rest too, with an offset of 0, and should return the
  /// same widgets at every offset (a `Transform` of 0, an `Opacity` of 1),
  /// so the story is not rebuilt mid-drag.
  final WrappedDismissTransitionBuilder? dismissTransitionBuilder;

  /// Builds the footer's share button in place of the built-in one, for
  /// your own label, icon or style. It still shows only on shareable slides
  /// and with `WrappedChromeTheme.showShareButton` on.
  final WrappedShareButtonBuilder? shareButtonBuilder;

  /// Builds the whole footer in place of the built-in one (overview, mute
  /// and share buttons). Shown while `WrappedChromeTheme.showFooter` is on.
  final WrappedFooterBuilder? footerBuilder;

  @override
  State<WrappedStoryView> createState() => _WrappedStoryViewState();
}

class _WrappedStoryViewState extends State<WrappedStoryView>
    with TickerProviderStateMixin, WidgetsBindingObserver
    implements WrappedStoryHost {
  WrappedController? _ownController;
  late WrappedController _controller;
  late SlideRuntime _active;
  final List<SlideRuntime> _exiting = [];
  late final Ticker _ticker;
  Duration _last = Duration.zero;
  final GlobalKey _captureKey = GlobalKey(debugLabel: 'wrapped capture');
  final GlobalKey _particleKey = GlobalKey(debugLabel: 'wrapped particles');
  FocusNode? _ownFocusNode;
  bool _reduceMotion = false;
  bool _wasPaused = false;
  bool _wasMuted = false;
  Duration _toastLeft = Duration.zero;
  String? _toastMessage;
  double _dragDx = 0;

  /// How far the story is pulled down by a swipe to dismiss.
  final ValueNotifier<double> _dismissOffset = ValueNotifier(0);
  AnimationController? _dismissSpring;
  bool _dismissDragging = false;

  /// Where the spring back started from.
  double _dismissSpringFrom = 0;

  WrappedTheme get _theme => widget.theme;

  FocusNode get _focusNode =>
      widget.focusNode ?? (_ownFocusNode ??= FocusNode(debugLabel: 'story'));

  @override
  void initState() {
    super.initState();
    _controller = widget.controller ?? (_ownController = WrappedController());
    attachStoryHost(_controller, this);
    _controller.addListener(_onControllerChanged);
    _controller.toast.addListener(_onToast);
    _wasPaused = _controller.isPaused;
    _wasMuted = _controller.isMuted;
    _applyThemeToEffects();
    _active = _createRuntime(_controller.index);
    _active.update(paused: _wasPaused);
    WidgetsBinding.instance.addObserver(this);
    _ticker = createTicker(_onTick);
    unawaited(_ticker.start());
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _enteredSlide(_active, initial: true);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce =
        widget.respectReducedMotion &&
        (MediaQuery.maybeDisableAnimationsOf(context) ?? false);
    if (reduce != _reduceMotion) {
      _reduceMotion = reduce;
      _controller.particles.confettiEnabled = !reduce;
      if (reduce) _controller.particles.clear();
      _active.update(reduceMotion: reduce);
      for (final r in _exiting) {
        r.update(reduceMotion: reduce);
      }
      _retargetGlow(immediate: reduce);
    }
  }

  @override
  void didUpdateWidget(WrappedStoryView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      _controller.removeListener(_onControllerChanged);
      _controller.toast.removeListener(_onToast);
      detachStoryHost(_controller, this);
      final next = widget.controller ?? WrappedController();
      _ownController?.dispose();
      _ownController = widget.controller == null ? next : null;
      _controller = next;
      attachStoryHost(_controller, this);
      _controller.addListener(_onControllerChanged);
      _controller.toast.addListener(_onToast);
      _controller.particles.confettiEnabled = !_reduceMotion;
      _applyThemeToEffects();
    }
    if (oldWidget.theme != widget.theme) _applyThemeToEffects();
    final count = widget.slides.length;
    if (_controller.index >= count) {
      // Not during build: moving the controller rebuilds this widget.
      SchedulerBinding.instance.addPostFrameCallback((_) {
        if (mounted) _controller.jumpTo(count - 1);
      });
    }
    final index = math.min(_active.index, count - 1);
    final slide = widget.slides[index];
    if (index != _active.index || slide.id != _active.slide.id) {
      _replaceActive(_createRuntime(_controller.index));
    } else {
      _active
        ..slide = slide
        ..count = count;
    }
    _retargetGlow();
  }

  @override
  void dispose() {
    _dismissSpring?.dispose();
    _dismissOffset.dispose();
    WidgetsBinding.instance.removeObserver(this);
    _ticker.dispose();
    if (!_controller.isCompleted) {
      widget.onDroppedOff?.call(_active.index, _active.id);
    }
    _controller.removeListener(_onControllerChanged);
    _controller.toast.removeListener(_onToast);
    detachStoryHost(_controller, this);
    final audio = widget.audioAdapter;
    if (audio != null) unawaited(audio.dispose());
    final active = _active;
    final exiting = [..._exiting];
    // Slides unmount after this; let their media let go of them first.
    SchedulerBinding.instance.addPostFrameCallback((_) {
      active.dispose();
      for (final r in exiting) {
        r.dispose();
      }
    });
    _ownController?.dispose();
    _ownFocusNode?.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------------
  // Slides

  SlideRuntime _createRuntime(int index) {
    final i = index.clamp(0, widget.slides.length - 1);
    final slide = widget.slides[i];
    final runtime = SlideRuntime(
      index: i,
      count: widget.slides.length,
      slide: slide,
      controller: _controller,
      reduceMotion: _reduceMotion,
    );
    runtime.contentExtent = slide.glowExtent ?? 0.6;
    runtime.update(paused: _controller.isPaused);
    return runtime;
  }

  void _replaceActive(SlideRuntime next) {
    final old = _active;
    _active = next;
    _disposeLater(old);
  }

  void _disposeLater(SlideRuntime runtime) {
    SchedulerBinding.instance.addPostFrameCallback((_) => runtime.dispose());
  }

  void _applyThemeToEffects() {
    final p = _controller.particles
      ..colors = _theme.confettiColors
      ..dustColor = _theme.dustColor
      ..designHeight = _theme.designSize.height;
    p.setDustCount(_theme.showDust ? _theme.dustCount : 0);
  }

  void _retargetGlow({bool immediate = false}) {
    final slide = _active.slide;
    _controller.glow.setTarget(
      slide: _active.index.toDouble(),
      extent: _active.contentExtent,
      palette: slide.background.palette ?? _theme.glowPalette,
      immediate: immediate || _reduceMotion,
    );
    _controller.particles.contentExtent = _active.contentExtent;
  }

  void _goTo(int index) {
    final old = _active;
    if (index == old.index) return;
    final dwell = old.dwell;
    old
      ..exitBackwards = index < old.index
      ..update(active: false);
    if (_reduceMotion || _theme.transitionDuration == Duration.zero) {
      _disposeLater(old);
    } else {
      _exiting.add(old);
    }
    _active = _createRuntime(index);
    _controller.particles.rain(Duration.zero);
    _controller.kick(0.8);
    _retargetGlow();
    widget.onSlideChanged?.call(_active.index, _active.id, dwell);
    _enteredSlide(_active);
    setState(() {});
  }

  void _restartActive() {
    final old = _active;
    _active = _createRuntime(old.index);
    _disposeLater(old);
    _controller.kick(0.8);
    _retargetGlow();
    _enteredSlide(_active);
    setState(() {});
  }

  void _enteredSlide(SlideRuntime runtime, {bool initial = false}) {
    setStoryProgress(_controller, runtime.progress);
    widget.onSlideViewed?.call(runtime.index, runtime.id);
    final audio = widget.audioAdapter;
    if (audio != null) {
      unawaited(
        audio.onSlide(runtime.index, runtime.slide, runtime.slide.audio),
      );
      unawaited(audio.setDucked(_shouldDuck(runtime.slide)));
      if (initial && _controller.isMuted) unawaited(audio.setMuted(true));
    }
    _precache(runtime.index + 1);
    if (initial) _precache(runtime.index);
  }

  bool _shouldDuck(WrappedSlide slide) =>
      !_controller.isMuted &&
      slide.background.kind == WrappedBackgroundKind.video;

  void _precache(int index) {
    if (index < 0 || index >= widget.slides.length || !mounted) return;
    for (final image in widget.slides[index].imagesToPrecache) {
      unawaited(precacheImage(image, context, onError: (_, _) {}));
    }
  }

  void _onContentSize(SlideRuntime runtime, Size size) {
    if (runtime.slide.glowExtent != null) return;
    final extent = (size.height / _theme.designSize.height).clamp(0.0, 1.0);
    runtime.contentExtent = extent;
    if (identical(runtime, _active)) _retargetGlow();
  }

  // ---------------------------------------------------------------------
  // Controller

  void _onControllerChanged() {
    if (!mounted) return;
    final c = _controller;
    if (c.index != _active.index) {
      _goTo(c.index);
    } else if (takeStoryRestartRequest(c)) {
      _restartActive();
    }
    final paused = c.isPaused;
    if (paused != _wasPaused) {
      _wasPaused = paused;
      _active.update(paused: paused);
      final audio = widget.audioAdapter;
      if (audio != null) unawaited(paused ? audio.pause() : audio.resume());
    }
    if (c.isMuted != _wasMuted) {
      _wasMuted = c.isMuted;
      _active.mutedChanged();
      final audio = widget.audioAdapter;
      if (audio != null) {
        unawaited(audio.setMuted(c.isMuted));
        unawaited(audio.setDucked(_shouldDuck(_active.slide)));
      }
    }
    setState(() {});
  }

  void _onToast() {
    final message = _controller.toast.value;
    if (message == null) return;
    setState(() {
      _toastMessage = message;
      _toastLeft = const Duration(milliseconds: 2200);
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    setStoryLifecyclePaused(_controller, state != AppLifecycleState.resumed);
  }

  // ---------------------------------------------------------------------
  // The one ticker

  void _onTick(Duration elapsed) {
    var dt = elapsed - _last;
    _last = elapsed;
    if (dt < Duration.zero) dt = Duration.zero;
    if (dt > const Duration(milliseconds: 50)) {
      dt = const Duration(milliseconds: 50);
    }
    final seconds = dt.inMicroseconds / Duration.microsecondsPerSecond;

    if (_toastMessage != null) {
      _toastLeft -= dt;
      if (_toastLeft <= Duration.zero) {
        expireStoryToast(_controller, _toastMessage!);
        setState(() => _toastMessage = null);
      }
    }

    _active.dwell += dt;
    if (_exiting.isNotEmpty) {
      final step =
          dt.inMicroseconds /
          math.max(1, _theme.transitionDuration.inMicroseconds);
      for (final r in [..._exiting]) {
        r.exit.value = math.min(1, r.exit.value + step);
        if (r.exit.value >= 1) {
          _exiting.remove(r);
          _disposeLater(r);
          setState(() {});
        }
      }
    }

    if (_controller.isPaused) return;

    if (!_reduceMotion) {
      _controller.glow.advance(seconds);
      _controller.particles
        ..kick = _controller.glow.kickStrength
        ..advance(seconds);
    }

    final active = _active;
    active.clock.advance(dt);
    _fireCues(active);
    if (!identical(active, _active)) return;

    if (!active.isBuffering) active.progressElapsed += dt;
    setStoryProgress(_controller, active.progress);
    final length = active.duration;
    if (length != null && active.progressElapsed >= length) {
      _controller.next(cause: WrappedNavigationCause.auto);
    }
  }

  void _fireCues(SlideRuntime runtime) {
    final cues = runtime.cues;
    while (runtime.nextCue < cues.length &&
        cues[runtime.nextCue].at <= runtime.clock.elapsed) {
      final cue = cues[runtime.nextCue++];
      switch (cue.kind) {
        case WrappedCueKind.kick:
          _controller.kick(cue.strength);
        case WrappedCueKind.cannons:
          _controller.cannons(cue.count);
        case WrappedCueKind.rain:
          _controller.rain(cue.length);
        case WrappedCueKind.callback:
          cue.callback!(_controller);
      }
      if (!identical(runtime, _active)) return;
    }
  }

  // ---------------------------------------------------------------------
  // Host

  @override
  int get slideCount => widget.slides.length;

  @override
  WrappedSlide slideAt(int index) => widget.slides[index];

  @override
  void handleAction(WrappedAction action) => widget.onAction?.call(action);

  @override
  void handleShare() {
    final onShare = widget.onShare;
    if (onShare == null) {
      _controller.showToast(_theme.labels.shareUnavailable);
      return;
    }
    onShare(_active.slide, _controller);
  }

  @override
  void handleCompleted() => widget.onCompleted?.call();

  @override
  Future<Uint8List?> capture(double pixelRatio) async {
    try {
      final scheduler = SchedulerBinding.instance;
      if (scheduler.hasScheduledFrame) {
        await scheduler.endOfFrame.timeout(
          const Duration(seconds: 1),
          onTimeout: () {},
        );
      }
      final boundary = _captureKey.currentContext?.findRenderObject();
      if (boundary is! RenderRepaintBoundary || !boundary.attached) {
        return null;
      }
      final image = await boundary.toImage(pixelRatio: pixelRatio);
      try {
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        return data?.buffer.asUint8List();
      } finally {
        image.dispose();
      }
    } catch (_) {
      return null;
    }
  }

  @override
  Offset? particlePositionOf(BuildContext context) {
    final box = context.findRenderObject();
    final layer = _particleKey.currentContext?.findRenderObject();
    if (box is! RenderBox || layer is! RenderBox) return null;
    if (!box.attached || !layer.attached || !box.hasSize) return null;
    return layer.globalToLocal(box.localToGlobal(box.size.center(Offset.zero)));
  }

  // ---------------------------------------------------------------------
  // Input

  bool get _rtl => Directionality.of(context) == TextDirection.rtl;

  void _forward(WrappedNavigationCause cause) => _controller.next(cause: cause);

  void _back(WrappedNavigationCause cause) =>
      _controller.previous(cause: cause);

  void _onTapUp(TapUpDetails details, double width) {
    if (_controller.isOverviewOpen || width <= 0) return;
    var x = details.localPosition.dx / width;
    if (_rtl) x = 1 - x;
    if (x < _theme.gestures.previousZoneFraction) {
      _back(WrappedNavigationCause.tap);
    } else {
      _forward(WrappedNavigationCause.tap);
    }
  }

  void _onDragEnd() {
    final dx = _dragDx;
    _dragDx = 0;
    if (_controller.isOverviewOpen) return;
    if (dx.abs() <= _theme.gestures.swipeThreshold) return;
    final towardsStart = dx < 0;
    // Swiping towards the start of the line goes forward, like turning a
    // page: left in left-to-right text, right in right-to-left.
    if (towardsStart != _rtl) {
      _forward(WrappedNavigationCause.swipe);
    } else {
      _back(WrappedNavigationCause.swipe);
    }
  }

  bool get _canDismiss =>
      widget.onDismissed != null && _theme.gestures.enableSwipeToDismiss;

  void _onDismissStart() {
    _dismissSpring?.stop();
    _dismissDragging = true;
    // Pauses everything and hides the controls, as a hold does.
    _controller.hold(true);
  }

  void _onDismissUpdate(DragUpdateDetails details) {
    if (!_dismissDragging) return;
    // Downwards only; pulling up does nothing.
    _dismissOffset.value = math.max(
      0,
      _dismissOffset.value + (details.primaryDelta ?? 0),
    );
  }

  void _onDismissEnd(DragEndDetails details) {
    if (!_dismissDragging) return;
    _dismissDragging = false;
    final g = _theme.gestures;
    final velocity = details.primaryVelocity ?? 0;
    if (_dismissOffset.value > g.dismissThreshold ||
        velocity > g.dismissVelocity) {
      // Stays held: the story should not play on while it is closing.
      widget.onDismissed?.call();
      return;
    }
    _springBack();
  }

  void _onDismissCancel() {
    if (!_dismissDragging) return;
    _dismissDragging = false;
    _springBack();
  }

  void _springBack() {
    _controller.hold(false);
    final from = _dismissOffset.value;
    if (from <= 0) return;
    _dismissSpringFrom = from;
    final spring = _dismissSpring ??= AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
    )..addListener(_onDismissSpring);
    spring
      ..stop()
      ..value = 0;
    unawaited(spring.forward());
  }

  void _onDismissSpring() {
    final t = Curves.easeOutCubic.transform(_dismissSpring!.value);
    _dismissOffset.value = _dismissSpringFrom * (1 - t);
  }

  /// The story drawn at [offset] down a drag to dismiss.
  Widget _dismissTransition(
    BuildContext context,
    double offset,
    double height,
    Widget child,
  ) {
    final progress = height <= 0 ? 0.0 : (offset / height).clamp(0.0, 1.0);
    final custom = widget.dismissTransitionBuilder;
    if (custom != null) return custom(context, offset, progress, child);
    switch (_theme.gestures.dismissStyle) {
      case WrappedDismissStyle.card:
        return Transform.translate(
          offset: Offset(0, offset),
          child: Transform.scale(
            scale: 1 - 0.15 * progress,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(
                math.min(1, progress * 8) * 24,
              ),
              child: child,
            ),
          ),
        );
      case WrappedDismissStyle.slide:
        return Transform.translate(offset: Offset(0, offset), child: child);
      case WrappedDismissStyle.fade:
        return Transform.translate(
          offset: Offset(0, offset),
          child: Opacity(opacity: 1 - 0.7 * progress, child: child),
        );
      case WrappedDismissStyle.zoom:
        return Opacity(
          opacity: 1 - 0.7 * progress,
          child: Transform.scale(scale: 1 - 0.3 * progress, child: child),
        );
    }
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    if (_controller.isOverviewOpen) {
      if (key == LogicalKeyboardKey.escape && event is KeyDownEvent) {
        _controller.closeOverview();
        return KeyEventResult.handled;
      }
      return KeyEventResult.ignored;
    }
    if (!_theme.gestures.enableKeyboard) return KeyEventResult.ignored;
    if (key == LogicalKeyboardKey.arrowRight) {
      _rtl
          ? _back(WrappedNavigationCause.keyboard)
          : _forward(WrappedNavigationCause.keyboard);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowLeft) {
      _rtl
          ? _forward(WrappedNavigationCause.keyboard)
          : _back(WrappedNavigationCause.keyboard);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.space && event is KeyDownEvent) {
      _controller.hold(!_controller.isHeld);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  Map<Type, GestureRecognizerFactory> _gestures(double width) {
    final g = _theme.gestures;
    return {
      if (g.enableTap)
        TapGestureRecognizer:
            GestureRecognizerFactoryWithHandlers<TapGestureRecognizer>(
              () => TapGestureRecognizer(debugOwner: this),
              (r) => r.onTapUp = (d) => _onTapUp(d, width),
            ),
      if (g.enableHold)
        LongPressGestureRecognizer:
            GestureRecognizerFactoryWithHandlers<LongPressGestureRecognizer>(
              () => LongPressGestureRecognizer(
                duration: g.holdDelay,
                debugOwner: this,
              ),
              (r) {
                r
                  ..onLongPressStart = ((_) => _controller.hold(true))
                  ..onLongPressEnd = ((_) => _controller.hold(false))
                  ..onLongPressCancel = (() => _controller.hold(false));
              },
            ),
      if (g.enableSwipe)
        HorizontalDragGestureRecognizer:
            GestureRecognizerFactoryWithHandlers<
              HorizontalDragGestureRecognizer
            >(() => HorizontalDragGestureRecognizer(debugOwner: this), (r) {
              r
                ..onStart = ((_) => _dragDx = 0)
                ..onUpdate = ((d) => _dragDx += d.primaryDelta ?? 0)
                ..onEnd = ((_) => _onDragEnd())
                ..onCancel = (() => _dragDx = 0);
            }),
      if (_canDismiss)
        VerticalDragGestureRecognizer:
            GestureRecognizerFactoryWithHandlers<VerticalDragGestureRecognizer>(
              () => VerticalDragGestureRecognizer(debugOwner: this),
              (r) {
                r
                  ..onStart = ((_) => _onDismissStart())
                  ..onUpdate = _onDismissUpdate
                  ..onEnd = _onDismissEnd
                  ..onCancel = _onDismissCancel;
              },
            ),
    };
  }

  // ---------------------------------------------------------------------
  // Build

  @override
  Widget build(BuildContext context) {
    final theme = _theme;
    return WrappedStoryScope(
      theme: theme,
      controller: _controller,
      reduceMotion: _reduceMotion,
      videoAdapter: widget.videoAdapter,
      child: DefaultTextStyle(
        style: theme.bodyStyle,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final frame = WrappedFrame(
              designSize: theme.designSize,
              fit: widget.fit,
              cornerRadius: theme.cornerRadius,
              landscapePadding: theme.landscapePadding,
              backdropColor: theme.backdropColor,
              builder: _buildFrame,
            );
            if (!_canDismiss) return frame;
            // Pulled down over the backdrop colour rather than whatever is
            // behind the view.
            return ColoredBox(
              color: theme.backdropColor,
              child: ValueListenableBuilder<double>(
                valueListenable: _dismissOffset,
                child: frame,
                // Always wrapped, even at rest: switching between the bare
                // frame and a transformed one would rebuild the story under
                // the finger and drop the drag.
                builder: (context, offset, child) => _dismissTransition(
                  context,
                  offset,
                  constraints.maxHeight,
                  child!,
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildFrame(BuildContext context, WrappedFrameGeometry g) {
    final theme = _theme;
    final runtimes = [..._exiting, _active];
    final width = g.frame.width;
    final labels = theme.labels;
    final count = widget.slides.length;

    final scene = RepaintBoundary(
      key: _captureKey,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ColoredBox(color: theme.backgroundColor),
          TopoGlowBackground(
            controller: _controller.glow,
            useShader: widget.useShader,
          ),
          for (final r in runtimes)
            KeyedSubtree(
              key: ValueKey(('background', r)),
              child: _SlideLayer(
                runtime: r,
                scale: g.scale,
                blur: false,
                child: WrappedSlideScope(
                  slide: r,
                  child: WrappedBackgroundView(
                    background: r.slide.background,
                    slide: r,
                  ),
                ),
              ),
            ),
          ParticleLayer(
            key: _particleKey,
            controller: _controller.particles,
            animate: false,
          ),
          for (final r in runtimes)
            KeyedSubtree(
              key: ValueKey(('content', r)),
              child: _SlideLayer(
                runtime: r,
                scale: g.scale,
                blur: true,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    DesignGrid(
                      rect: g.grid,
                      designSize: theme.designSize,
                      child: _buildContent(r),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );

    final chrome = theme.chrome;
    final slide = _active.slide;
    final held = _controller.isHeld;
    final chromeLayer = IgnorePointer(
      ignoring: held,
      child: AnimatedOpacity(
        opacity: held ? 0 : 1,
        duration: const Duration(milliseconds: 250),
        child: Stack(
          fit: StackFit.expand,
          children: [
            DesignGrid(
              rect: g.grid,
              designSize: theme.designSize,
              child: Stack(
                children: [
                  if (chrome.showProgressBars)
                    Positioned(
                      top: 11,
                      left: 18,
                      right: 18,
                      height: 5,
                      child: WrappedProgressBars(
                        count: count,
                        index: _active.index,
                        progress: _controller.progress,
                        trackColor: chrome.progressTrackColor,
                        fillColor: chrome.progressFillColor,
                      ),
                    ),
                  if (chrome.showFooter)
                    Positioned(
                      left: 18,
                      right: 18,
                      bottom: 14,
                      child: widget.footerBuilder != null
                          ? Builder(
                              builder: (context) => widget.footerBuilder!(
                                context,
                                WrappedFooterDetails(
                                  controller: _controller,
                                  index: _active.index,
                                  count: count,
                                  shareable: slide.shareable,
                                  hasSound: slide.hasSound,
                                ),
                              ),
                            )
                          : WrappedFooter(
                              controller: _controller,
                              shareable: slide.shareable,
                              hasSound: slide.hasSound,
                              shareButtonBuilder: widget.shareButtonBuilder,
                            ),
                    ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 76,
                    child: Center(child: WrappedToast(message: _toastMessage)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );

    final previousZone = theme.gestures.previousZoneFraction;
    final zones = <Widget>[
      Positioned(
        top: 0,
        bottom: 0,
        width: width * previousZone,
        left: _rtl ? null : 0,
        right: _rtl ? 0 : null,
        child: Semantics(
          button: true,
          enabled: _active.index > 0,
          label: labels.previous,
          onTap: () => _back(WrappedNavigationCause.tap),
          child: const SizedBox.expand(),
        ),
      ),
      Positioned(
        top: 0,
        bottom: 0,
        width: width * (1 - previousZone),
        left: _rtl ? 0 : null,
        right: _rtl ? null : 0,
        child: Semantics(
          button: true,
          label: labels.next,
          onTap: () => _forward(WrappedNavigationCause.tap),
          child: const SizedBox.expand(),
        ),
      ),
    ];

    final overviewOpen = _controller.isOverviewOpen;
    return Focus(
      focusNode: _focusNode,
      autofocus: widget.autofocus,
      onKeyEvent: _onKey,
      child: RawGestureDetector(
        behavior: HitTestBehavior.opaque,
        gestures: overviewOpen ? const {} : _gestures(width),
        child: Stack(
          fit: StackFit.expand,
          children: [
            ...zones,
            scene,
            chromeLayer,
            if (overviewOpen)
              Positioned.fill(
                child: WrappedOverviewGrid(
                  titles: [for (final s in widget.slides) s.title],
                  current: _active.index,
                  onClose: _controller.closeOverview,
                  onSelect: (i) {
                    _controller
                      ..closeOverview()
                      ..jumpTo(i, cause: WrappedNavigationCause.grid);
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent(SlideRuntime r) {
    final slide = r.slide;
    final theme = _theme;
    final builder = slide.builder;
    final overlay = slide.overlayBuilder;
    Widget content = Stack(
      fit: StackFit.expand,
      children: [
        if (builder != null)
          Padding(
            padding: slide.contentPadding ?? theme.contentPadding,
            child: Align(
              alignment: slide.contentAlignment,
              child: SizeReporter(
                onSize: (size) => _onContentSize(r, size),
                child: Builder(builder: (context) => builder(context, r)),
              ),
            ),
          ),
        if (overlay != null)
          Positioned.fill(
            child: Builder(builder: (context) => overlay(context, r)),
          ),
      ],
    );
    content = Semantics(
      container: true,
      explicitChildNodes: true,
      label: theme.labels.slide(
        r.index,
        r.count,
        slide.semanticLabel ?? slide.title,
      ),
      child: content,
    );
    return WrappedSlideScope(slide: r, child: content);
  }
}

/// A slide's layer, animating out when the slide leaves.
class _SlideLayer extends StatelessWidget {
  const _SlideLayer({
    required this.runtime,
    required this.scale,
    required this.blur,
    required this.child,
  });

  final SlideRuntime runtime;
  final double scale;
  final bool blur;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    // The tree keeps the same shape when the slide starts leaving, so its
    // state (videos, animations) is not rebuilt.
    final leaving = !runtime.isActive;
    return IgnorePointer(
      ignoring: leaving,
      child: ExcludeSemantics(
        excluding: leaving,
        child: ValueListenableBuilder<double>(
          valueListenable: runtime.exit,
          child: child,
          builder: (context, value, child) {
            final t = Curves.easeIn.transform(value);
            final back = runtime.exitBackwards;
            final grow = 1 + (back ? -0.04 : 0.04) * t;
            Widget result = Transform(
              alignment: Alignment.center,
              transform: Matrix4.translationValues(
                0,
                (back ? 26 : -26) * t * scale,
                0,
              )..multiply(Matrix4.diagonal3Values(grow, grow, 1)),
              child: child,
            );
            if (blur) {
              final sigma = 6 * t * scale;
              result = ImageFiltered(
                enabled: sigma > 0.05,
                imageFilter: ui.ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
                child: result,
              );
            }
            return Opacity(opacity: (1 - t).clamp(0.0, 1.0), child: result);
          },
        ),
      ),
    );
  }
}
