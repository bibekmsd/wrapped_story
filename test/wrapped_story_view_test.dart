import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wrapped_story/wrapped_story.dart';

import 'support.dart';

void main() {
  late WrappedController controller;
  late List<String> events;

  setUp(() {
    controller = WrappedController();
    events = [];
  });
  tearDown(() => controller.dispose());

  Future<void> pumpStory(
    WidgetTester tester, {
    List<WrappedSlide>? slides,
    TextDirection direction = TextDirection.ltr,
    bool reduceMotion = false,
    WrappedVideoAdapter? videoAdapter,
    WrappedShareCallback? onShare,
    WrappedTheme theme = const WrappedTheme(),
    VoidCallback? onDismissed,
    WrappedDismissTransitionBuilder? dismissTransitionBuilder,
    WrappedShareButtonBuilder? shareButtonBuilder,
    WrappedFooterBuilder? footerBuilder,
  }) async {
    usePhoneSurface(tester);
    await tester.pumpWidget(
      host(
        WrappedStoryView(
          controller: controller,
          theme: theme,
          videoAdapter: videoAdapter,
          slides: slides ?? [textSlide('a'), textSlide('b'), textSlide('c')],
          onSlideViewed: (i, id) => events.add('viewed $i $id'),
          onSlideChanged: (i, id, dwell) =>
              events.add('changed $i $id ${dwell.inMilliseconds ~/ 100}'),
          onCompleted: () => events.add('completed'),
          onDroppedOff: (i, id) => events.add('dropped $i $id'),
          onAction: (a) => events.add('action ${a.name} ${a.slideId}'),
          onShare: onShare,
          onDismissed: onDismissed,
          dismissTransitionBuilder: dismissTransitionBuilder,
          shareButtonBuilder: shareButtonBuilder,
          footerBuilder: footerBuilder,
        ),
        direction: direction,
        reduceMotion: reduceMotion,
      ),
    );
    await tester.pump();
  }

  group('navigation', () {
    testWidgets('shows the first slide and reports it', (tester) async {
      await pumpStory(tester);
      expect(find.text('Slide a'), findsOneWidget);
      expect(controller.length, 3);
      expect(controller.currentSlide!.id, 'a');
      expect(events, ['viewed 0 a']);
    });

    testWidgets('tap right goes forward, tap left goes back', (tester) async {
      await pumpStory(tester);
      await advance(tester, const Duration(milliseconds: 300));
      await tester.tapAt(const Offset(350, 360));
      await tester.pump();
      expect(controller.index, 1);
      expect(controller.lastNavigation, WrappedNavigationCause.tap);
      expect(events, contains('changed 1 b 3'));

      await tester.tapAt(const Offset(60, 360));
      await tester.pump();
      expect(controller.index, 0);
      expect(events.last, 'viewed 0 a');
    });

    testWidgets('right-to-left mirrors the tap zones', (tester) async {
      await pumpStory(tester, direction: TextDirection.rtl);
      // The 32% "previous" zone is now on the right, so the left goes on.
      await tester.tapAt(const Offset(60, 360));
      await tester.pump();
      expect(controller.index, 1);
      await tester.tapAt(const Offset(370, 360));
      await tester.pump();
      expect(controller.index, 0);
    });

    testWidgets('swipes change slides', (tester) async {
      await pumpStory(tester);
      await tester.dragFrom(const Offset(300, 360), const Offset(-120, 0));
      await tester.pump();
      expect(controller.index, 1);
      expect(controller.lastNavigation, WrappedNavigationCause.swipe);
      await tester.dragFrom(const Offset(100, 360), const Offset(120, 0));
      await tester.pump();
      expect(controller.index, 0);

      // A short swipe is ignored.
      await tester.dragFrom(const Offset(300, 360), const Offset(-30, 0));
      await tester.pump();
      expect(controller.index, 0);
    });

    testWidgets('swipes are mirrored right-to-left', (tester) async {
      await pumpStory(tester, direction: TextDirection.rtl);
      await tester.dragFrom(const Offset(100, 360), const Offset(120, 0));
      await tester.pump();
      expect(controller.index, 1);
    });

    testWidgets('arrow keys and space', (tester) async {
      await pumpStory(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pump();
      expect(controller.index, 1);
      expect(controller.lastNavigation, WrappedNavigationCause.keyboard);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pump();
      expect(controller.index, 0);

      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pump();
      expect(controller.isHeld, isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pump();
      expect(controller.isHeld, isFalse);
    });

    testWidgets('arrow keys are mirrored right-to-left', (tester) async {
      await pumpStory(tester, direction: TextDirection.rtl);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pump();
      expect(controller.index, 1);
    });

    testWidgets('slides advance on their own and complete', (tester) async {
      await pumpStory(tester);
      await advance(tester, const Duration(milliseconds: 1100));
      expect(controller.index, 1);
      expect(controller.lastNavigation, WrappedNavigationCause.auto);
      await advance(tester, const Duration(milliseconds: 2200));
      expect(controller.index, 2);
      expect(events.where((e) => e == 'completed'), hasLength(1));
      expect(controller.isCompleted, isTrue);
      expect(controller.progress.value, 1);

      // Completed stories do not report a drop-off.
      await tester.pumpWidget(const SizedBox());
      expect(events.where((e) => e.startsWith('dropped')), isEmpty);
    });

    testWidgets('manual slides wait for the viewer', (tester) async {
      await pumpStory(
        tester,
        slides: [
          textSlide('a', duration: const WrappedDuration.manual()),
          textSlide('b'),
        ],
      );
      await advance(tester, const Duration(seconds: 3));
      expect(controller.index, 0);
      expect(controller.progress.value, 1);
    });

    testWidgets('closing early reports a drop-off', (tester) async {
      await pumpStory(tester);
      await tester.tapAt(const Offset(350, 360));
      await tester.pump();
      await tester.pumpWidget(const SizedBox());
      expect(events.last, 'dropped 1 b');
    });

    testWidgets('previous on the first slide restarts it', (tester) async {
      await pumpStory(tester);
      await advance(tester, const Duration(milliseconds: 500));
      expect(controller.progress.value, greaterThan(0.4));
      controller.previous();
      await tester.pump();
      await tester.pump();
      expect(controller.progress.value, lessThan(0.1));
      expect(controller.index, 0);
    });
  });

  group('swipe to dismiss', () {
    testWidgets('a long drag down calls onDismissed', (tester) async {
      await pumpStory(tester, onDismissed: () => events.add('dismissed'));
      await tester.dragFrom(const Offset(200, 200), const Offset(0, 200));
      await tester.pump();
      expect(events, contains('dismissed'));
      expect(controller.index, 0, reason: 'a vertical drag is not a swipe');
    });

    testWidgets('a quick flick down dismisses from a short drag', (
      tester,
    ) async {
      await pumpStory(tester, onDismissed: () => events.add('dismissed'));
      await tester.flingFrom(const Offset(200, 200), const Offset(0, 60), 2000);
      await tester.pump();
      expect(events, contains('dismissed'));
    });

    testWidgets('a short slow drag springs back and plays on', (tester) async {
      await pumpStory(tester, onDismissed: () => events.add('dismissed'));
      final gesture = await tester.startGesture(const Offset(200, 200));
      for (var i = 0; i < 6; i++) {
        await gesture.moveBy(const Offset(0, 10));
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(controller.isPaused, isTrue, reason: 'paused while dragged');
      await advance(tester, const Duration(milliseconds: 200));
      await gesture.up();
      await advance(tester, const Duration(milliseconds: 300));
      expect(events, isNot(contains('dismissed')));
      expect(controller.isHeld, isFalse);
      expect(controller.isPaused, isFalse);
    });

    testWidgets('dragging up does nothing', (tester) async {
      await pumpStory(tester, onDismissed: () => events.add('dismissed'));
      await tester.dragFrom(const Offset(200, 500), const Offset(0, -300));
      await tester.pump();
      expect(events, isNot(contains('dismissed')));
    });

    testWidgets('is off without onDismissed or when disabled', (tester) async {
      await pumpStory(tester);
      await tester.dragFrom(const Offset(200, 200), const Offset(0, 300));
      await tester.pump();
      expect(controller.isHeld, isFalse);

      await pumpStory(
        tester,
        onDismissed: () => events.add('dismissed'),
        theme: const WrappedTheme(
          gestures: WrappedGestureConfig(enableSwipeToDismiss: false),
        ),
      );
      await tester.dragFrom(const Offset(200, 200), const Offset(0, 300));
      await tester.pump();
      expect(events, isNot(contains('dismissed')));
    });

    for (final style in WrappedDismissStyle.values) {
      testWidgets('the ${style.name} style follows the drag', (tester) async {
        await pumpStory(
          tester,
          onDismissed: () {},
          theme: WrappedTheme(
            gestures: WrappedGestureConfig(dismissStyle: style),
          ),
        );
        final gesture = await tester.startGesture(const Offset(200, 200));
        await gesture.moveBy(const Offset(0, 20));
        await gesture.moveBy(const Offset(0, 60));
        await tester.pump();
        expect(tester.takeException(), isNull);
        await gesture.up();
        await advance(tester, const Duration(milliseconds: 300));
      });
    }

    testWidgets('a custom transition builder is used', (tester) async {
      final offsets = <double>[];
      await pumpStory(
        tester,
        onDismissed: () {},
        dismissTransitionBuilder: (context, offset, progress, child) {
          offsets.add(offset);
          return child;
        },
      );
      final gesture = await tester.startGesture(const Offset(200, 200));
      await gesture.moveBy(const Offset(0, 20));
      await gesture.moveBy(const Offset(0, 60));
      await tester.pump();
      expect(offsets, isNotEmpty);
      expect(offsets.last, greaterThan(0));
      await gesture.up();
      await advance(tester, const Duration(milliseconds: 300));
    });

    test('settings take part in copyWith and equality', () {
      const base = WrappedGestureConfig();
      expect(base.enableSwipeToDismiss, isTrue);
      expect(base.dismissStyle, WrappedDismissStyle.card);
      final changed = base.copyWith(
        dismissThreshold: 90,
        dismissVelocity: 500,
        dismissStyle: WrappedDismissStyle.fade,
      );
      expect(
        changed,
        const WrappedGestureConfig(
          dismissThreshold: 90,
          dismissVelocity: 500,
          dismissStyle: WrappedDismissStyle.fade,
        ),
      );
      expect(changed, isNot(base));
    });
  });

  group('custom footer', () {
    testWidgets('a custom share button runs onShare', (tester) async {
      await pumpStory(
        tester,
        onShare: (slide, c) => events.add('shared ${slide.id}'),
        shareButtonBuilder: (context, share) =>
            GestureDetector(onTap: share, child: const Text('Send it')),
      );
      expect(find.text('Send it'), findsOneWidget);
      expect(find.text('Share'), findsNothing);
      await tester.tap(find.text('Send it'));
      await tester.pump();
      expect(events, contains('shared a'));
    });

    testWidgets('a footer builder replaces the footer', (tester) async {
      WrappedFooterDetails? seen;
      await pumpStory(
        tester,
        footerBuilder: (context, details) {
          seen = details;
          return const Text('My footer');
        },
      );
      expect(find.text('My footer'), findsOneWidget);
      expect(find.text('Share'), findsNothing);
      expect(seen?.index, 0);
      expect(seen?.count, 3);
      expect(seen?.controller, same(controller));
    });

    testWidgets('the overview button can be hidden', (tester) async {
      await pumpStory(
        tester,
        theme: const WrappedTheme(
          chrome: WrappedChromeTheme(showOverviewButton: false),
        ),
      );
      expect(find.bySemanticsLabel('See all slides'), findsNothing);
    });
  });

  group('hold to pause', () {
    testWidgets('a long press freezes progress, then resumes', (tester) async {
      await pumpStory(tester);
      await advance(tester, const Duration(milliseconds: 200));
      final gesture = await tester.startGesture(const Offset(300, 360));
      await advance(tester, const Duration(milliseconds: 300));
      expect(controller.isHeld, isTrue);
      expect(controller.isPaused, isTrue);

      final frozen = controller.progress.value;
      final glowTime = controller.glow.time;
      await advance(tester, const Duration(seconds: 2));
      expect(controller.progress.value, frozen);
      expect(controller.glow.time, glowTime);
      expect(controller.index, 0, reason: 'no auto advance while held');

      await gesture.up();
      await tester.pump();
      expect(controller.isHeld, isFalse);
      expect(controller.index, 0, reason: 'releasing a hold is not a tap');
      await advance(tester, const Duration(milliseconds: 200));
      expect(controller.progress.value, greaterThan(frozen));
    });

    testWidgets('a quick tap is not a hold', (tester) async {
      await pumpStory(tester);
      final gesture = await tester.startGesture(const Offset(300, 360));
      await advance(tester, const Duration(milliseconds: 100));
      expect(controller.isHeld, isFalse);
      await gesture.up();
      await tester.pump();
      expect(controller.index, 1);
    });

    testWidgets('holding freezes entrance motion too', (tester) async {
      await pumpStory(
        tester,
        slides: [
          WrappedSlide(
            id: 'motion',
            builder: (context, slide) => const RevealUp(
              duration: Duration(seconds: 1),
              child: Text('rising'),
            ),
          ),
        ],
      );
      await advance(tester, const Duration(milliseconds: 300));
      controller.hold(true);
      await tester.pump();
      double opacity() => tester
          .widget<Opacity>(
            find
                .ancestor(
                  of: find.text('rising'),
                  matching: find.byType(Opacity),
                )
                .first,
          )
          .opacity;
      final before = opacity();
      expect(before, inExclusiveRange(0, 1));
      await advance(tester, const Duration(seconds: 1));
      expect(opacity(), before);
      controller.hold(false);
      await advance(tester, const Duration(seconds: 1));
      expect(
        find.ancestor(of: find.text('rising'), matching: find.byType(Opacity)),
        findsWidgets,
      );
    });

    testWidgets('the app going to the background pauses', (tester) async {
      await pumpStory(tester);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      expect(controller.isPausedByLifecycle, isTrue);
      expect(controller.isPaused, isTrue);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(controller.isPaused, isFalse);
    });
  });

  group('actions and chrome', () {
    testWidgets('a WrappedButton sends its action without moving on', (
      tester,
    ) async {
      await pumpStory(
        tester,
        slides: [
          WrappedSlide(
            id: 'shop',
            builder: (context, slide) =>
                const WrappedButton(label: 'Buy now', action: 'checkout'),
          ),
          textSlide('b'),
        ],
      );
      await tester.tap(find.text('Buy now'));
      await tester.pump();
      expect(events, contains('action checkout shop'));
      expect(controller.index, 0);
    });

    testWidgets('next button moves on and bursts confetti', (tester) async {
      await pumpStory(
        tester,
        slides: [
          WrappedSlide(
            id: 'intro',
            builder: (context, slide) => const WrappedButton(
              label: 'Tap to begin',
              style: WrappedButtonStyle.text,
              burst: true,
              next: true,
            ),
          ),
          textSlide('b'),
        ],
      );
      await tester.tap(find.text('Tap to begin'));
      await tester.pump();
      expect(controller.index, 1);
      expect(controller.particles.paperCount, 16);
    });

    testWidgets('controller.emit reports the current slide', (tester) async {
      await pumpStory(tester);
      controller.jumpTo(2);
      await tester.pump();
      controller.emit('mentor', payload: 7);
      expect(events.last, 'action mentor c');
    });

    testWidgets('share calls onShare, or shows a toast', (tester) async {
      WrappedSlide? shared;
      await pumpStory(tester, onShare: (slide, c) => shared = slide);
      await tester.tap(find.text('Share'));
      await tester.pump();
      expect(shared!.id, 'a');

      controller.dispose();
      controller = WrappedController();
      await pumpStory(tester);
      await tester.tap(find.text('Share'));
      await tester.pump();
      expect(find.text('Sharing is not set up'), findsOneWidget);
      await advance(tester, const Duration(milliseconds: 2400));
      expect(controller.toast.value, isNull);
    });

    testWidgets('overview grid pauses and jumps', (tester) async {
      await pumpStory(tester);
      await tester.tap(find.bySemanticsLabel('See all slides'));
      await tester.pump();
      expect(controller.isOverviewOpen, isTrue);
      expect(controller.isPaused, isTrue);
      expect(find.text('All slides'), findsOneWidget);

      await tester.tap(find.text('Title c'));
      await tester.pump();
      expect(controller.isOverviewOpen, isFalse);
      expect(controller.index, 2);
      expect(controller.lastNavigation, WrappedNavigationCause.grid);
    });

    testWidgets('escape closes the overview grid', (tester) async {
      await pumpStory(tester);
      controller.openOverview();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump();
      expect(controller.isOverviewOpen, isFalse);
    });

    testWidgets('chrome can be hidden', (tester) async {
      await pumpStory(
        tester,
        theme: const WrappedTheme(
          chrome: WrappedChromeTheme(
            showFooter: false,
            showProgressBars: false,
          ),
        ),
      );
      expect(find.byType(WrappedProgressBars), findsNothing);
      expect(find.text('Share'), findsNothing);
    });

    testWidgets('navigation zones and slides have semantics', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpStory(tester);
      expect(find.bySemanticsLabel('Next slide'), findsOneWidget);
      expect(find.bySemanticsLabel('Previous slide'), findsOneWidget);
      expect(
        find.bySemanticsLabel(RegExp('Slide 1 of 3: Title a')),
        findsOneWidget,
      );
      handle.dispose();
    });

    testWidgets('cues fire on the slide clock', (tester) async {
      await pumpStory(
        tester,
        slides: [
          textSlide(
            'party',
            duration: const WrappedDuration.manual(),
            cues: [
              const WrappedCue.cannons(Duration(milliseconds: 500), count: 20),
              WrappedCue.call(
                const Duration(milliseconds: 600),
                (c) => events.add('cue'),
              ),
            ],
          ),
        ],
      );
      await advance(tester, const Duration(milliseconds: 450));
      expect(controller.particles.paperCount, 0);
      await advance(tester, const Duration(milliseconds: 100));
      expect(controller.particles.paperCount, 20);
      await advance(tester, const Duration(milliseconds: 100));
      expect(events, contains('cue'));
    });

    testWidgets('captures the slide as a PNG', (tester) async {
      await pumpStory(tester);
      final bytes = await tester.runAsync(
        () => controller.captureCurrentSlide(pixelRatio: 1),
      );
      expect(bytes, isNotNull);
      // PNG signature.
      expect(bytes!.sublist(0, 4), [0x89, 0x50, 0x4E, 0x47]);
    });
  });

  group('reduced motion', () {
    testWidgets('text shows at once and no confetti flies', (tester) async {
      await pumpStory(
        tester,
        reduceMotion: true,
        slides: [
          WrappedSlide(
            id: 'calm',
            duration: const WrappedDuration.manual(),
            cues: const [WrappedCue.cannons(Duration.zero)],
            builder: (context, slide) =>
                const RevealWordByWord('Hello there world'),
          ),
        ],
      );
      await tester.pump();
      for (final o in tester.widgetList<Opacity>(
        find.descendant(
          of: find.byType(RevealWordByWord),
          matching: find.byType(Opacity),
        ),
      )) {
        expect(o.opacity, 1);
      }
      expect(controller.particles.paperCount, 0);
      final time = controller.glow.time;
      await advance(tester, const Duration(milliseconds: 500));
      expect(controller.glow.time, time, reason: 'the glow stands still');
    });

    testWidgets('can be ignored with respectReducedMotion: false', (
      tester,
    ) async {
      usePhoneSurface(tester);
      await tester.pumpWidget(
        host(
          WrappedStoryView(
            controller: controller,
            respectReducedMotion: false,
            slides: [textSlide('a')],
          ),
          reduceMotion: true,
        ),
      );
      final time = controller.glow.time;
      await advance(tester, const Duration(milliseconds: 200));
      expect(controller.glow.time, greaterThan(time));
    });
  });

  group('video', () {
    WrappedSlide videoSlide(String id) => WrappedSlide.video(
      id: id,
      video: WrappedVideoSource.network('https://example.com/$id.mp4'),
    );

    testWidgets('plays with the story, matches its length', (tester) async {
      final adapter = FakeVideoAdapter();
      await pumpStory(
        tester,
        videoAdapter: adapter,
        slides: [videoSlide('clip'), textSlide('b')],
      );
      await tester.pump();
      final video = adapter.created.single;
      expect(video.calls, contains('initialize'));
      expect(video.playing, isTrue);
      expect(find.bySemanticsLabel('Mute'), findsOneWidget);

      // Holding pauses the video.
      controller.hold(true);
      await tester.pump();
      expect(video.playing, isFalse);
      controller.hold(false);
      await tester.pump();
      expect(video.playing, isTrue, reason: video.calls.join(', '));

      // Mute sets the volume to zero.
      controller.toggleMute();
      await tester.pump();
      expect(video.volume, 0);
      controller.toggleMute();
      await tester.pump();
      expect(video.volume, 1);

      // The slide lasts as long as the 2 s video.
      await advance(tester, const Duration(milliseconds: 1500));
      expect(controller.index, 0);
      await advance(tester, const Duration(milliseconds: 700));
      expect(controller.index, 1);

      // The player is released once the slide has left.
      await advance(tester, const Duration(milliseconds: 600));
      expect(video.disposed, isTrue);
      expect(video.volume, 0);
    });

    testWidgets('buffering holds the progress bar', (tester) async {
      final adapter = FakeVideoAdapter();
      await pumpStory(
        tester,
        videoAdapter: adapter,
        slides: [videoSlide('clip'), textSlide('b')],
      );
      await tester.pump();
      final video = adapter.created.single..buffering = true;
      await advance(tester, const Duration(milliseconds: 100));
      final held = controller.progress.value;
      await advance(tester, const Duration(seconds: 3));
      expect(controller.progress.value, held);
      expect(controller.index, 0);
      video.buffering = false;
      await advance(tester, const Duration(milliseconds: 300));
      expect(controller.progress.value, greaterThan(held));
    });

    testWidgets('without an adapter the glow shows through', (tester) async {
      await pumpStory(tester, slides: [videoSlide('clip'), textSlide('b')]);
      await advance(tester, const Duration(milliseconds: 100));
      expect(tester.takeException(), isNull);
      // Falls back to matchVideo's 15 s default.
      expect(controller.progress.value, lessThan(0.05));
    });
  });

  testWidgets('a rebuilt slide list keeps the current slide', (tester) async {
    usePhoneSurface(tester);
    Widget build(String label) => host(
      WrappedStoryView(
        controller: controller,
        slides: [
          WrappedSlide(
            id: 'a',
            duration: const WrappedDuration.manual(),
            builder: (context, slide) => Text(label),
          ),
        ],
      ),
    );
    await tester.pumpWidget(build('one'));
    await advance(tester, const Duration(milliseconds: 300));
    await tester.pumpWidget(build('two'));
    await tester.pump();
    expect(find.text('two'), findsOneWidget);
  });

  testWidgets('removing slides clamps the current index', (tester) async {
    usePhoneSurface(tester);
    Widget build(int n) => host(
      WrappedStoryView(
        controller: controller,
        slides: [for (var i = 0; i < n; i++) textSlide('$i')],
      ),
    );
    await tester.pumpWidget(build(4));
    controller.jumpTo(3);
    await tester.pump();
    await tester.pumpWidget(build(2));
    await tester.pump();
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(controller.index, 1);
    expect(find.text('Slide 1'), findsOneWidget);
  });
}
