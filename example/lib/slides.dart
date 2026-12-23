import 'package:flutter/widgets.dart';
import 'package:wrapped_story/wrapped_story.dart';

const _photo = NetworkImage('https://picsum.photos/id/1036/900/1600');
const _sticker = NetworkImage('https://picsum.photos/id/1011/400/400');
const _butterfly = WrappedVideoSource.network(
  'https://flutter.github.io/assets-for-api-docs/assets/videos/butterfly.mp4',
);
const _bee = WrappedVideoSource.network(
  'https://flutter.github.io/assets-for-api-docs/assets/videos/bee.mp4',
  looping: true,
  volume: 0.4,
);

/// Every kind of slide, as one year-in-review story.
List<WrappedSlide> buildSlides() => [
  // 1. Shader glow and kinetic typography.
  WrappedSlide(
    id: 'intro',
    title: 'Your 2026, unfolded',
    duration: const WrappedDuration.manual(),
    cues: const [WrappedCue.kick(Duration(milliseconds: 2900), strength: 1.2)],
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
            duration: const Duration(milliseconds: 900),
            child: GleamText('Reality', style: theme.headingStyle(63)),
          ),
          const SizedBox(height: 56),
          const RevealUp(
            delay: Duration(milliseconds: 1900),
            child: WrappedButton(
              label: 'Tap to begin',
              icon: WrappedGlyph.arrowForward,
              style: WrappedButtonStyle.text,
              next: true,
            ),
          ),
        ],
      );
    },
  ),

  // 2. One big number, counting up.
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

  // 3. Slot-machine reels and pop-in arithmetic.
  WrappedSlide(
    id: 'number',
    title: 'Your number',
    duration: const WrappedDuration.fixed(Duration(seconds: 6)),
    cues: const [WrappedCue.kick(Duration(milliseconds: 2200), strength: 1.6)],
    builder: (context, slide) {
      final theme = WrappedTheme.of(context);
      final big = theme.headingStyle(75, color: theme.highlightColor);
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
          const SizedBox(height: 6),
          DigitReel(
            value: 10,
            style: big,
            delay: const Duration(milliseconds: 1400),
          ),
          const SizedBox(height: 24),
          RevealWordByWord(
            'A year of | new beginnings',
            style: theme.headingStyle(36),
            textAlign: TextAlign.center,
            delay: const Duration(milliseconds: 3000),
          ),
        ],
      );
    },
  ),

  // 4. A photo with Ken Burns motion and a scrim.
  WrappedSlide.image(
    id: 'summit',
    title: 'Highest point',
    image: _photo,
    builder: (context, slide) {
      final theme = WrappedTheme.of(context);
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          RevealUp(child: Text('HIGHEST POINT', style: theme.eyebrowStyle)),
          const SizedBox(height: 6),
          RevealWordByWord(
            '3,140 m above | everything else',
            style: theme.headingStyle(40),
            delay: const Duration(milliseconds: 300),
          ),
          const SizedBox(height: 60),
        ],
      );
    },
  ),

  // 5. A ranked list.
  WrappedSlide(
    id: 'top',
    title: 'Your top workouts',
    duration: const WrappedDuration.fixed(Duration(milliseconds: 8500)),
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

  // 6. A full-screen video, exactly as long as the video.
  WrappedSlide.video(
    id: 'clip',
    title: 'Your best moment',
    video: _butterfly,
    builder: (context, slide) {
      final theme = WrappedTheme.of(context);
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          RevealUp(child: Text('BEST MOMENT', style: theme.eyebrowStyle)),
          RevealWordByWord(
            'The day it | all clicked',
            style: theme.headingStyle(40),
            delay: const Duration(milliseconds: 300),
          ),
          const SizedBox(height: 60),
        ],
      );
    },
  ),

  // 7. Mixed media: video, sticker, drawing, text, confetti and a button.
  WrappedSlide(
    id: 'badge',
    title: 'Badge unlocked',
    duration: const WrappedDuration.fixed(Duration(seconds: 10)),
    background: const WrappedBackground.video(_bee),
    cues: const [WrappedCue.cannons(Duration(milliseconds: 900), count: 90)],
    overlayBuilder: (context, slide) => const Stack(
      children: [
        Positioned(
          top: 92,
          right: 28,
          child: RevealPop(
            delay: Duration(milliseconds: 600),
            child: _Sticker(),
          ),
        ),
      ],
    ),
    builder: (context, slide) {
      final theme = WrappedTheme.of(context);
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 120),
          Row(
            children: [
              AnimatedPathDraw(
                path: Path()
                  ..moveTo(3, 13)
                  ..lineTo(9, 19)
                  ..lineTo(21, 5),
                viewBox: const Size(24, 24),
                size: const Size(34, 34),
                strokeWidth: 2.6,
                color: theme.highlightColor,
                delay: const Duration(milliseconds: 400),
                duration: const Duration(milliseconds: 700),
                semanticsLabel: 'Done',
              ),
              const SizedBox(width: 10),
              RevealUp(
                child: Text('BADGE UNLOCKED', style: theme.eyebrowStyle),
              ),
            ],
          ),
          const SizedBox(height: 8),
          RevealWordByWord(
            'Top 2% of | early risers',
            style: theme.headingStyle(42),
            delay: const Duration(milliseconds: 500),
          ),
          const SizedBox(height: 36),
          const RevealUp(
            delay: Duration(milliseconds: 2200),
            child: WrappedButton(
              label: 'Claim my badge',
              action: 'claim-badge',
              payload: 'early-riser',
              burst: true,
              expand: true,
            ),
          ),
        ],
      );
    },
  ),

  // 8. The shareable summary card.
  WrappedSlide(
    id: 'summary',
    title: 'Your 2026, wrapped',
    duration: const WrappedDuration.manual(),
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
        WrappedSummaryStat('Longest streak', '100 days'),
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

  // 9. A letter-by-letter goodbye.
  WrappedSlide(
    id: 'bye',
    title: 'See you in 2027',
    duration: const WrappedDuration.manual(),
    builder: (context, slide) {
      final theme = WrappedTheme.of(context);
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          RevealWordByWord(
            'We can not wait | to see your 2027',
            style: theme.headingStyle(38, color: theme.highlightColor),
            delay: const Duration(milliseconds: 200),
          ),
          const SizedBox(height: 42),
          RevealCharByChar(
            'Happy|New|Year',
            style: theme.headingStyle(69).copyWith(height: 0.985),
            delay: const Duration(milliseconds: 1300),
          ),
        ],
      );
    },
  ),
];

class _Sticker extends StatelessWidget {
  const _Sticker();

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: 0.12,
      child: Container(
        width: 110,
        height: 110,
        padding: const EdgeInsets.all(5),
        decoration: BoxDecoration(
          color: const Color(0xFFFFFFFF),
          borderRadius: BorderRadius.circular(14),
          boxShadow: const [
            BoxShadow(color: Color(0x66000000), blurRadius: 18),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: const WrappedImage(
            image: _sticker,
            kenBurns: KenBurns.none,
            semanticLabel: 'A canoe on a lake at sunrise',
          ),
        ),
      ),
    );
  }
}
