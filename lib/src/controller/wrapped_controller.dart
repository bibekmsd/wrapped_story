import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../effects/particle_layer.dart';
import '../effects/topo_glow_background.dart';
import '../models/wrapped_action.dart';
import '../models/wrapped_slide.dart';

/// What a story view does for its controller. Not exported.
abstract interface class WrappedStoryHost {
  /// Number of slides.
  int get slideCount;

  /// The slide at [index].
  WrappedSlide slideAt(int index);

  /// Delivers an action to `onAction`.
  void handleAction(WrappedAction action);

  /// Runs `onShare`, or shows a toast without it.
  void handleShare();

  /// The viewer finished the last slide.
  void handleCompleted();

  /// Captures the current slide as PNG bytes.
  Future<Uint8List?> capture(double pixelRatio);

  /// The centre of [context]'s widget in the particle layer's coordinates.
  Offset? particlePositionOf(BuildContext context);
}

/// Connects [controller] to the story view [host]. Not exported.
void attachStoryHost(WrappedController controller, WrappedStoryHost host) {
  assert(
    controller._host == null || identical(controller._host, host),
    'A WrappedController can only drive one WrappedStoryView at a time.',
  );
  controller._host = host;
  controller._clampIndex();
}

/// Disconnects [controller] from [host]. Not exported.
void detachStoryHost(WrappedController controller, WrappedStoryHost host) {
  if (identical(controller._host, host)) controller._host = null;
}

/// Sets the progress of the current slide. Not exported.
void setStoryProgress(WrappedController controller, double value) =>
    controller._progress.value = value;

/// Sets whether the app is in the background. Not exported.
void setStoryLifecyclePaused(WrappedController controller, bool paused) {
  if (controller._lifecyclePaused == paused) return;
  controller._lifecyclePaused = paused;
  controller._notify();
}

/// Consumes a request to restart the current slide, made by `previous` on
/// the first slide. Not exported.
bool takeStoryRestartRequest(WrappedController controller) {
  final restart = controller._restart;
  controller._restart = false;
  return restart;
}

/// Hides the toast if it still shows [message]. Not exported.
void expireStoryToast(WrappedController controller, String message) {
  if (controller._toast.value == message) controller._toast.value = null;
}

/// Drives a `WrappedStoryView`: moves between slides, pauses, mutes, fires
/// confetti, sends actions and captures slides as images.
///
/// ```dart
/// final controller = WrappedController();
///
/// WrappedStoryView(controller: controller, slides: slides);
///
/// controller.next();
/// controller.pause();
/// controller.cannons(120);
/// final png = await controller.captureCurrentSlide(pixelRatio: 3);
/// ```
///
/// Slides reach it through `WrappedSlideScope.of(context).controller`. It
/// notifies its listeners when the slide, pause, mute or overview state
/// changes; [progress] ticks separately. One controller drives one story at
/// a time. Dispose it when you are done.
class WrappedController extends ChangeNotifier {
  /// Creates a controller that starts on slide [initialIndex].
  WrappedController({int initialIndex = 0, bool muted = false})
    : assert(initialIndex >= 0),
      _index = initialIndex,
      _muted = muted;

  WrappedStoryHost? _host;
  int _index;
  bool _held = false;
  bool _userPaused = false;
  bool _lifecyclePaused = false;
  bool _overviewOpen = false;
  bool _muted;
  bool _completed = false;
  bool _disposed = false;
  bool _restart = false;
  WrappedNavigationCause _lastNavigation = WrappedNavigationCause.programmatic;
  final ValueNotifier<double> _progress = ValueNotifier<double>(0);
  final ValueNotifier<String?> _toast = ValueNotifier<String?>(null);

  /// The glow's animated state. The story advances it.
  final TopoGlowController glow = TopoGlowController();

  /// The dust and confetti. The story advances it.
  final ParticleController particles = ParticleController();

  /// Index of the current slide.
  int get index => _index;

  /// Number of slides, or 0 before the story is built.
  int get length => _host?.slideCount ?? 0;

  /// Whether a story view is using this controller.
  bool get isAttached => _host != null;

  /// The current slide, or `null` before the story is built.
  WrappedSlide? get currentSlide {
    final host = _host;
    if (host == null || host.slideCount == 0) return null;
    return host.slideAt(_index);
  }

  /// Whether this is the first slide.
  bool get isFirst => _index == 0;

  /// Whether this is the last slide.
  bool get isLast => _host != null && _index >= length - 1;

  /// Whether the viewer has finished the last slide.
  bool get isCompleted => _completed;

  /// Whether the story is paused for any reason: [pause], a hold, the
  /// overview grid or the app being in the background.
  bool get isPaused =>
      _held || _userPaused || _lifecyclePaused || _overviewOpen;

  /// Whether the viewer is pressing and holding the screen.
  bool get isHeld => _held;

  /// Whether [pause] was called (and not [resume]).
  bool get isPausedByUser => _userPaused;

  /// Whether the app is in the background.
  bool get isPausedByLifecycle => _lifecyclePaused;

  /// Whether the overview grid is open.
  bool get isOverviewOpen => _overviewOpen;

  /// Whether video and soundtrack are muted.
  bool get isMuted => _muted;

  /// How the story reached the current slide.
  WrappedNavigationCause get lastNavigation => _lastNavigation;

  /// Progress through the current slide, 0..1. Updated every frame.
  ValueListenable<double> get progress => _progress;

  /// The toast message showing, or `null`.
  ValueListenable<String?> get toast => _toast;

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  void _clampIndex() {
    final n = length;
    if (n > 0 && _index > n - 1) _index = n - 1;
  }

  /// Goes to the next slide. On the last slide, marks the story completed
  /// and calls `onCompleted` once.
  void next({
    WrappedNavigationCause cause = WrappedNavigationCause.programmatic,
  }) {
    if (_host != null && _index >= length - 1) {
      if (!_completed) {
        _completed = true;
        _host?.handleCompleted();
        _notify();
      }
      return;
    }
    jumpTo(_index + 1, cause: cause);
  }

  /// Goes to the previous slide, or restarts the first one.
  void previous({
    WrappedNavigationCause cause = WrappedNavigationCause.programmatic,
  }) {
    if (_index == 0) {
      _lastNavigation = cause;
      _restart = true;
      _notify();
      return;
    }
    jumpTo(_index - 1, cause: cause);
  }

  /// Goes to slide [index], clamped to the story.
  void jumpTo(
    int index, {
    WrappedNavigationCause cause = WrappedNavigationCause.programmatic,
  }) {
    var target = index < 0 ? 0 : index;
    if (_host != null && target > length - 1) target = length - 1;
    if (target == _index) return;
    _index = target;
    _lastNavigation = cause;
    _progress.value = 0;
    if (target < length - 1) _completed = false;
    _notify();
  }

  /// Pauses the story until [resume].
  void pause() {
    if (_userPaused) return;
    _userPaused = true;
    _notify();
  }

  /// Resumes after [pause].
  void resume() {
    if (!_userPaused) return;
    _userPaused = false;
    _notify();
  }

  /// Pauses or resumes.
  void togglePause() => _userPaused ? resume() : pause();

  /// Sets whether the viewer is holding the screen, which pauses the story
  /// and hides the controls.
  void hold(bool held) {
    if (_held == held) return;
    _held = held;
    _notify();
  }

  /// Mutes or unmutes video and soundtrack.
  void setMuted(bool muted) {
    if (_muted == muted) return;
    _muted = muted;
    _notify();
  }

  /// Toggles [isMuted].
  void toggleMute() => setMuted(!_muted);

  /// Opens the overview grid of all slides. The story pauses while it is
  /// open.
  void openOverview() {
    if (_overviewOpen) return;
    _overviewOpen = true;
    _notify();
  }

  /// Closes the overview grid.
  void closeOverview() {
    if (!_overviewOpen) return;
    _overviewOpen = false;
    _notify();
  }

  /// Pulses the glow and speeds up the dust.
  void kick([double strength = 1]) => glow.kick(strength);

  /// Fires [count] papers of confetti from the bottom corners.
  void cannons([int count = 150]) => particles.cannons(count);

  /// Rains confetti from the top for [length].
  void rain([Duration length = const Duration(milliseconds: 4500)]) =>
      particles.rain(length);

  /// Bursts confetti from [position], in logical pixels from the frame's
  /// top left.
  void burst(Offset position, {int count = 16}) =>
      particles.burst(position, count: count);

  /// Bursts confetti from the centre of the widget of [context], such as a
  /// button that was just pressed, and pulses the glow.
  void burstFrom(BuildContext context, {int count = 16}) {
    final position = _host?.particlePositionOf(context);
    if (position == null) return;
    kick();
    particles.burst(position, count: count);
  }

  /// Sends the action [name] to `WrappedStoryView.onAction`.
  void emit(String name, {Object? payload}) {
    final host = _host;
    if (host == null || host.slideCount == 0) return;
    host.handleAction(
      WrappedAction(
        name: name,
        slideIndex: _index,
        slideId: host.slideAt(_index).id,
        payload: payload,
      ),
    );
  }

  /// Runs `WrappedStoryView.onShare` for the current slide.
  void share() => _host?.handleShare();

  /// Shows [message] briefly above the footer.
  void showToast(String message) {
    _toast.value = null;
    _toast.value = message;
  }

  /// Captures the current slide (background, confetti and content, without
  /// the progress bars and footer) as PNG bytes at [pixelRatio] times its
  /// logical size.
  ///
  /// Returns `null` if the story is not on screen or cannot be painted.
  /// Video frames are included where the platform allows it.
  Future<Uint8List?> captureCurrentSlide({double pixelRatio = 3.0}) async {
    final host = _host;
    if (host == null) return null;
    return host.capture(pixelRatio);
  }

  @override
  void dispose() {
    _disposed = true;
    _progress.dispose();
    _toast.dispose();
    glow.dispose();
    particles.dispose();
    super.dispose();
  }
}
