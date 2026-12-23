import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wrapped_story/wrapped_story.dart';

import 'support.dart';

void main() {
  Future<void> pumpAlone(
    WidgetTester tester,
    Widget child, {
    bool reduceMotion = false,
  }) async {
    await tester.pumpWidget(
      host(Center(child: child), reduceMotion: reduceMotion),
    );
  }

  Iterable<double> opacities(WidgetTester tester, Finder of) => tester
      .widgetList<Opacity>(
        find.descendant(of: of, matching: find.byType(Opacity)),
      )
      .map((o) => o.opacity);

  testWidgets('RevealWordByWord reveals words in turn, outside a story', (
    tester,
  ) async {
    await pumpAlone(
      tester,
      const RevealWordByWord(
        'one two | three',
        stagger: Duration(milliseconds: 100),
        duration: Duration(milliseconds: 300),
      ),
    );
    expect(find.text('one'), findsOneWidget);
    expect(find.text('three'), findsOneWidget);
    expect(find.text('|'), findsNothing);
    await tester.pump(const Duration(milliseconds: 150));
    final mid = opacities(tester, find.byType(RevealWordByWord)).toList();
    expect(mid.first, greaterThan(mid.last));
    await tester.pump(const Duration(milliseconds: 600));
    expect(opacities(tester, find.byType(RevealWordByWord)), isEmpty);
    expect(
      const RevealWordByWord(
        'a b c',
        stagger: Duration(milliseconds: 100),
        duration: Duration(milliseconds: 300),
      ).totalDuration,
      const Duration(milliseconds: 500),
    );
  });

  testWidgets('RevealWordByWord reads as one label', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpAlone(tester, const RevealWordByWord('Your | year'));
    expect(find.bySemanticsLabel('Your   year'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('RevealCharByChar splits letters', (tester) async {
    await pumpAlone(tester, const RevealCharByChar('Hi|Yo'));
    expect(find.text('H'), findsOneWidget);
    expect(find.text('o'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    expect(opacities(tester, find.byType(RevealCharByChar)), isEmpty);
  });

  testWidgets('RevealUp, RevealSlide and RevealPop settle', (tester) async {
    await pumpAlone(
      tester,
      const Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          RevealUp(child: Text('up')),
          RevealSlide(child: Text('side')),
          RevealPop(child: Text('pop')),
        ],
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(opacities(tester, find.byType(Column)), isNotEmpty);
    await tester.pump(const Duration(seconds: 1));
    expect(opacities(tester, find.byType(Column)), isEmpty);
  });

  testWidgets('reduce motion shows everything at once', (tester) async {
    await pumpAlone(
      tester,
      const Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          RevealUp(delay: Duration(seconds: 5), child: Text('up')),
          AnimatedCountUp(value: 1234, delay: Duration(seconds: 5)),
        ],
      ),
      reduceMotion: true,
    );
    expect(opacities(tester, find.byType(Column)), isEmpty);
    expect(find.text('1,234'), findsOneWidget);
  });

  testWidgets('AnimatedCountUp counts and formats', (tester) async {
    await pumpAlone(
      tester,
      const AnimatedCountUp(value: 48210, suffix: ' min'),
    );
    expect(find.text('0 min'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.text('48,210 min'), findsNothing);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('48,210 min'), findsOneWidget);

    const custom = AnimatedCountUp(value: 3.5, fractionDigits: 1, prefix: r'$');
    expect(custom.formatValue(1234.5), r'$1,234.5');
    expect(
      AnimatedCountUp(value: 1, format: (v) => '${v.round()}%').formatValue(21),
      '21%',
    );
  });

  testWidgets('DigitReel lands on its number', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpAlone(tester, const DigitReel(value: 27, minDigits: 3));
    expect(find.bySemanticsLabel('27'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    expect(
      const DigitReel(
        value: 27,
        minDigits: 3,
        stagger: Duration(milliseconds: 100),
      ).totalDuration,
      const Duration(milliseconds: 1700),
    );
    handle.dispose();
  });

  testWidgets('DiagonalSheen and GleamText loop', (tester) async {
    await pumpAlone(
      tester,
      const Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          DiagonalSheen(
            delay: Duration.zero,
            child: SizedBox(width: 100, height: 40),
          ),
          GleamText('Reality'),
        ],
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(
      find.descendant(
        of: find.byType(DiagonalSheen),
        matching: find.byType(CustomPaint),
      ),
      findsWidgets,
    );
    expect(find.byType(ShaderMask), findsOneWidget);
    // Loops never settle, but must keep rendering without errors.
    await tester.pump(const Duration(seconds: 10));
    expect(tester.takeException(), isNull);
  });

  testWidgets('AnimatedPathDraw draws its path', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpAlone(
      tester,
      AnimatedPathDraw(
        path: Path()
          ..moveTo(3, 13)
          ..lineTo(9, 19)
          ..lineTo(21, 5),
        viewBox: const Size(24, 24),
        size: const Size(48, 48),
        semanticsLabel: 'Done',
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    expect(find.bySemanticsLabel('Done'), findsOneWidget);
    expect(tester.getSize(find.byType(AnimatedPathDraw)), const Size(48, 48));
    handle.dispose();
  });

  testWidgets('TopoGlowBackground and ParticleLayer run on their own', (
    tester,
  ) async {
    final particles = ParticleController();
    addTearDown(particles.dispose);
    await pumpAlone(
      tester,
      SizedBox(
        width: 200,
        height: 300,
        child: Stack(
          children: [
            const TopoGlowBackground(palette: TopoGlowPalette.aurora),
            ParticleLayer(controller: particles, animate: true),
          ],
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 16));
    expect(particles.size, const Size(200, 300));
    particles.cannons(10);
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump(const Duration(milliseconds: 16));
    expect(particles.paperCount, 10);
    expect(tester.takeException(), isNull);
  });

  testWidgets('WrappedFrame letterboxes a landscape window', (tester) async {
    tester.view
      ..physicalSize = const Size(1200, 800)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    late WrappedFrameGeometry geometry;
    await tester.pumpWidget(
      host(
        WrappedFrame(
          builder: (context, g) {
            geometry = g;
            return const SizedBox.expand();
          },
        ),
      ),
    );
    expect(geometry.frame.height, 760);
    expect(geometry.frame.width, closeTo(427.5, 0.01));
    expect(geometry.radius, greaterThan(0));
    expect(geometry.scale, closeTo(760 / 720, 1e-9));

    final fill = const WrappedFrame(
      builder: _empty,
      fit: WrappedFrameFit.fill,
    ).layout(const Size(1200, 800));
    expect(fill.frame, const Rect.fromLTWH(0, 0, 1200, 800));
    expect(fill.grid.height, 800);
  });

  testWidgets('WrappedImage shows its error builder', (tester) async {
    await pumpAlone(
      tester,
      SizedBox(
        width: 100,
        height: 100,
        child: WrappedImage(
          image: const AssetImage('missing.png'),
          errorBuilder: (context) => const Text('no image'),
        ),
      ),
    );
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pump();
    await tester.pump();
    expect(find.text('no image'), findsOneWidget);
  });

  testWidgets('presets build', (tester) async {
    usePhoneSurface(tester);
    final controller = WrappedController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      host(
        WrappedStoryView(
          controller: controller,
          slides: [
            WrappedSlide(
              id: 'stat',
              builder: (context, slide) => const WrappedBigStatSlide(
                eyebrow: 'MINUTES',
                headline: 'You listened for',
                value: 48210,
                unit: 'minutes',
                caption: '33 days of music',
              ),
            ),
            WrappedSlide(
              id: 'reel',
              builder: (context, slide) => const WrappedBigStatSlide(
                value: 7,
                style: WrappedStatStyle.reel,
              ),
            ),
            WrappedSlide(
              id: 'list',
              builder: (context, slide) => const WrappedTopListSlide(
                eyebrow: 'ON REPEAT',
                title: 'Top songs',
                highlightIndex: 0,
                items: [
                  WrappedListItem(title: 'One', subtitle: 'A', trailing: '9'),
                  WrappedListItem(title: 'Two'),
                ],
              ),
            ),
            WrappedSlide(
              id: 'summary',
              builder: (context, slide) => const WrappedSummaryCardSlide(
                eyebrow: 'YOUR YEAR',
                owner: "ALEX'S 2026",
                headline: 'The Explorer',
                highlights: [WrappedListItem(title: 'Marathon')],
                stats: [WrappedSummaryStat('Top genre', 'Indie')],
                tiles: [
                  WrappedSummaryTile(label: 'WORD', value: 'Rise', sheen: true),
                  WrappedSummaryTile(label: 'ERA', value: 'Big dreams era'),
                ],
                shareLabel: 'Share my year',
              ),
            ),
          ],
        ),
      ),
    );
    for (var i = 0; i < 4; i++) {
      await advance(tester, const Duration(seconds: 4));
      expect(tester.takeException(), isNull);
      controller.next();
      await tester.pump();
    }
    expect(find.text('Share my year'), findsOneWidget);
    await tester.tap(find.text('Share my year'));
    await tester.pump();
    expect(controller.toast.value, 'Sharing is not set up');
  });
}

Widget _empty(BuildContext context, WrappedFrameGeometry g) => const SizedBox();
