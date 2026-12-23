// Renders the README and pub.dev media from the real widgets and shader.
//
//   flutter test tool/media/generate_media_test.dart
//   sh tool/media/encode.sh
//
// Frames go to build/media; encode.sh turns them into WebP. macOS only: it
// borrows Georgia and Arial from the system for text (tests otherwise draw
// every glyph as a box). Not part of the published package.
@Tags(['media'])
library;

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wrapped_story/src/effects/topo_glow_background.dart';
import 'package:wrapped_story/wrapped_story.dart';

const _fonts = '/System/Library/Fonts/Supplemental';
const _out = 'build/media';
const _pixelRatio = 540 / 405;

Future<void> _loadFont(String family, List<String> files) async {
  final loader = FontLoader(family);
  for (final f in files) {
    final bytes = File('$_fonts/$f').readAsBytesSync();
    loader.addFont(Future.value(ByteData.view(bytes.buffer)));
  }
  await loader.load();
}

const _theme = WrappedTheme(fontFamily: 'Arial', headingFontFamily: 'Georgia');

List<WrappedSlide> _slides() => [
  WrappedSlide(
    id: 'intro',
    title: 'Your 2026, unfolded',
    duration: const WrappedDuration.fixed(Duration(seconds: 5)),
    builder: (context, slide) {
      final theme = WrappedTheme.of(context);
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          RevealUp(
            child: Text('YOUR 2026 · UNFOLDED', style: theme.eyebrowStyle),
          ),
          const SizedBox(height: 7),
          RevealWordByWord(
            '2026 was the year | your plans | turned into',
            style: theme.headingStyle(40),
            delay: const Duration(milliseconds: 200),
          ),
          RevealUp(
            delay: const Duration(milliseconds: 1100),
            child: GleamText('Reality', style: theme.headingStyle(63)),
          ),
          const SizedBox(height: 56),
          const RevealUp(
            delay: Duration(milliseconds: 1900),
            child: WrappedButton(
              label: 'Tap to begin',
              icon: WrappedGlyph.arrowForward,
              style: WrappedButtonStyle.text,
            ),
          ),
        ],
      );
    },
  ),
  WrappedSlide(
    id: 'minutes',
    title: 'Minutes moved',
    cues: const [WrappedCue.kick(Duration(milliseconds: 2400))],
    builder: (context, slide) => const WrappedBigStatSlide(
      eyebrow: 'YOUR YEAR IN MOTION',
      headline: 'You kept moving for',
      value: 48210,
      unit: 'minutes',
      caption: 'That is 33 days, start to finish.',
    ),
  ),
  WrappedSlide(
    id: 'number',
    title: 'Your number',
    builder: (context, slide) {
      final theme = WrappedTheme.of(context);
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          RevealUp(child: Text('YOUR LUCKY NUMBER', style: theme.eyebrowStyle)),
          const SizedBox(height: 10),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final (i, part) in [
                '2',
                '+',
                '0',
                '+',
                '2',
                '+',
                '6',
                '=',
              ].indexed)
                RevealPop(
                  delay: Duration(milliseconds: 300 + 120 * i),
                  child: Text(part, style: theme.headingStyle(46)),
                ),
            ],
          ),
          DigitReel(
            value: 10,
            style: theme.headingStyle(110, color: theme.highlightColor),
            delay: const Duration(milliseconds: 1400),
          ),
          const SizedBox(height: 24),
          RevealWordByWord(
            'A year of | new beginnings',
            style: theme.headingStyle(36),
            textAlign: TextAlign.center,
            delay: const Duration(milliseconds: 2600),
          ),
        ],
      );
    },
  ),
  WrappedSlide(
    id: 'top',
    title: 'Your top workouts',
    background: const WrappedBackground.glow(palette: TopoGlowPalette.ocean),
    builder: (context, slide) => const WrappedTopListSlide(
      eyebrow: 'ON REPEAT',
      title: 'Your top | workouts',
      highlightIndex: 2,
      items: [
        WrappedListItem(
          title: 'Morning run',
          subtitle: '5.2 km',
          trailing: '212',
        ),
        WrappedListItem(
          title: 'Hill repeats',
          subtitle: '8 × 90 s',
          trailing: '87',
        ),
        WrappedListItem(title: 'Long ride', subtitle: '64 km', trailing: '41'),
        WrappedListItem(title: 'Yoga flow', subtitle: '30 min', trailing: '38'),
      ],
    ),
  ),
  WrappedSlide(
    id: 'summary',
    title: 'Your 2026, wrapped',
    cues: const [
      WrappedCue.cannons(Duration(milliseconds: 1300)),
      WrappedCue.rain(Duration(milliseconds: 2300)),
      WrappedCue.cannons(Duration(milliseconds: 3300), count: 70),
    ],
    builder: (context, slide) => const WrappedSummaryCardSlide(
      eyebrow: 'YOUR 2026, WRAPPED',
      owner: "ALEX'S 2026",
      headline: 'The Fearless Explorer',
      highlights: [
        WrappedListItem(title: 'First marathon', subtitle: 'Running · Apr 14'),
        WrappedListItem(title: 'Summit day', subtitle: 'Hiking · Jul 2'),
        WrappedListItem(title: '100-day streak', subtitle: 'Habit · Oct 9'),
      ],
      stats: [
        WrappedSummaryStat('Minutes', '48,210'),
        WrappedSummaryStat('Top workout', 'Morning run'),
        WrappedSummaryStat('Streak', '100 days'),
      ],
      tiles: [
        WrappedSummaryTile(label: 'MY 2026 WORD', value: 'Rise', sheen: true),
        WrappedSummaryTile(
          label: 'MY ERA',
          value: 'Early mornings, big views',
          color: Color(0xFFEEE2D0),
          labelColor: Color(0xFF5B5B5B),
          valueColor: Color(0xFF2A2320),
        ),
      ],
      shareLabel: 'Share my 2026',
    ),
  ),
];

void main() {
  testWidgets('render media', (tester) async {
    // Tests draw shadows unblurred by default; the media should not.
    debugDisableShadows = false;
    await tester.runAsync(() async {
      await _loadFont('Georgia', ['Georgia Bold.ttf', 'Georgia.ttf']);
      await _loadFont('Arial', ['Arial.ttf', 'Arial Bold.ttf']);
      await TopoGlowProgram.load();
    });
    expect(TopoGlowProgram.program, isNotNull, reason: 'shader must load');

    tester.view
      ..physicalSize = const Size(405, 720)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final controller = WrappedController();
    addTearDown(controller.dispose);
    final key = GlobalKey();
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(size: Size(405, 720)),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: RepaintBoundary(
            key: key,
            child: WrappedStoryView(
              controller: controller,
              theme: _theme,
              slides: _slides(),
            ),
          ),
        ),
      ),
    );

    Future<void> run(Duration d) async {
      var left = d;
      const frame = Duration(milliseconds: 1000 ~/ 30);
      while (left > Duration.zero) {
        final step = left < frame ? left : frame;
        await tester.pump(step);
        left -= step;
      }
    }

    var frame = 0;
    Future<void> shoot(String dir) async {
      final boundary =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      await tester.runAsync(() async {
        final image = await boundary.toImage(pixelRatio: _pixelRatio);
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        image.dispose();
        final file = File(
          '$_out/$dir/${(frame++).toString().padLeft(4, '0')}.png',
        );
        file.parent.createSync(recursive: true);
        file.writeAsBytesSync(data!.buffer.asUint8List());
      });
    }

    Future<void> record(
      String dir,
      Duration length, {
      int fps = 15,
      bool append = false,
    }) async {
      if (!append) frame = 0;
      // ignore: avoid_print
      print('$dir starts on slide ${controller.index}');
      final step = Duration(microseconds: 1000000 ~/ fps);
      var t = Duration.zero;
      while (t < length) {
        await shoot(dir);
        await run(step);
        t += step;
      }
    }

    Future<void> still(String name) async {
      // ignore: avoid_print
      print('$name on slide ${controller.index}');
      frame = 0;
      await shoot(name);
    }

    // Hero: starts fully revealed, so its first frame (the pub.dev
    // thumbnail) is already the whole picture, then the count-up.
    await run(const Duration(milliseconds: 2600));
    await still('intro_still');
    await record('hero', const Duration(milliseconds: 2000));
    controller.next();
    await record('hero', const Duration(milliseconds: 3600), append: true);

    // Motion kit: reels and pops.
    controller.next();
    await record('motion', const Duration(milliseconds: 4200));

    // Top list in the ocean palette.
    controller.next();
    await run(const Duration(milliseconds: 3200));
    await still('top_list');

    // Summary card with confetti in flight.
    controller.next();
    await run(const Duration(milliseconds: 1700));
    await still('summary');
    await record('summary_anim', const Duration(milliseconds: 3600));

    // Remove the story first, then restore the test default.
    await tester.pumpWidget(const SizedBox());
    debugDisableShadows = true;
  });
}
