import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wrapped_story/wrapped_story.dart';

/// Lays the test surface out as a 405 × 720 phone, so the 9:16 frame fills
/// it exactly.
void usePhoneSurface(WidgetTester tester) {
  tester.view
    ..physicalSize = const Size(405, 720)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

/// Wraps [child] like an app would.
Widget host(
  Widget child, {
  TextDirection direction = TextDirection.ltr,
  bool reduceMotion = false,
}) {
  return MediaQuery(
    data: MediaQueryData(
      size: const Size(405, 720),
      disableAnimations: reduceMotion,
    ),
    child: Directionality(textDirection: direction, child: child),
  );
}

/// Advances time in frames of 16 ms. The story clamps long frames, so one
/// long `pump` would not move it far.
Future<void> advance(WidgetTester tester, Duration duration) async {
  const frame = Duration(milliseconds: 16);
  var left = duration;
  while (left > Duration.zero) {
    final step = left < frame ? left : frame;
    await tester.pump(step);
    left -= step;
  }
}

/// A text-only slide that shows [label].
WrappedSlide textSlide(
  String id, {
  WrappedDuration duration = const WrappedDuration.fixed(Duration(seconds: 1)),
  List<WrappedCue> cues = const [],
  WrappedBackground background = const WrappedBackground.glow(),
}) {
  return WrappedSlide(
    id: id,
    title: 'Title $id',
    duration: duration,
    cues: cues,
    background: background,
    builder: (context, slide) => Text('Slide $id'),
  );
}

/// A video player that tests drive by hand.
class FakeVideoController implements WrappedVideoController {
  /// Creates a fake for [source].
  FakeVideoController(this.source);

  /// The source it was created for.
  final WrappedVideoSource source;

  /// Calls received, in order.
  final List<String> calls = [];

  /// Completes initialization.
  final ValueNotifier<bool> ready = ValueNotifier<bool>(false);

  final ValueNotifier<bool> _buffering = ValueNotifier<bool>(false);
  final ValueNotifier<Object?> _error = ValueNotifier<Object?>(null);

  /// The length reported once initialized.
  Duration? length = const Duration(seconds: 2);

  /// Last volume set.
  double volume = 1;

  /// Whether play was the last of play and pause.
  bool playing = false;

  /// Whether dispose was called.
  bool disposed = false;

  /// Sets whether the fake is buffering.
  set buffering(bool value) => _buffering.value = value;

  @override
  Future<void> initialize() async {
    calls.add('initialize');
    ready.value = true;
  }

  @override
  Future<void> play() async {
    calls.add('play');
    playing = true;
  }

  @override
  Future<void> pause() async {
    calls.add('pause');
    playing = false;
  }

  @override
  Future<void> seekTo(Duration position) async => calls.add('seek');

  @override
  Future<void> setVolume(double volume) async {
    calls.add('volume $volume');
    this.volume = volume;
  }

  @override
  ValueListenable<bool> get isBuffering => _buffering;

  @override
  ValueListenable<bool> get isReady => ready;

  @override
  ValueListenable<Object?> get error => _error;

  @override
  Duration? get duration => length;

  @override
  Duration get position => Duration.zero;

  @override
  double? get aspectRatio => 9 / 16;

  @override
  Widget buildView(BuildContext context) =>
      const ColoredBox(color: Color(0xFF336699));

  @override
  Future<void> dispose() async {
    calls.add('dispose');
    disposed = true;
  }
}

/// Creates [FakeVideoController]s and remembers them.
class FakeVideoAdapter extends WrappedVideoAdapter {
  /// Every controller created, oldest first.
  final List<FakeVideoController> created = [];

  @override
  WrappedVideoController create(WrappedVideoSource source) {
    final c = FakeVideoController(source);
    created.add(c);
    return c;
  }
}
