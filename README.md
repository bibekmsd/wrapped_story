# wrapped_story

[![pub package](https://img.shields.io/pub/v/wrapped_story.svg)](https://pub.dev/packages/wrapped_story)
[![pub points](https://img.shields.io/pub/points/wrapped_story)](https://pub.dev/packages/wrapped_story/score)
[![likes](https://img.shields.io/pub/likes/wrapped_story)](https://pub.dev/packages/wrapped_story/score)
[![CI](https://github.com/bibekmsd/wrapped_story/actions/workflows/ci.yml/badge.svg)](https://github.com/bibekmsd/wrapped_story/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)

Cinematic, tap-through **year in review** stories for Flutter, in the style
of Spotify Wrapped and Instagram stories. Build a recap story from text,
images, video or all three on one slide, over an animated fragment shader
glow, with confetti, kinetic typography and a shareable summary card you can
export as a PNG.

Zero dependencies beyond Flutter's widgets layer: no Material, no Cupertino,
no video plugin unless you add one.

<p align="center">
  <img src="https://raw.githubusercontent.com/bibekmsd/wrapped_story/main/screenshots/hero.webp" width="300" alt="A year-in-review story: glowing saffron and lilac contour bands around a headline that reveals word by word, then a number counting up to 48,210 minutes.">
  <img src="https://raw.githubusercontent.com/bibekmsd/wrapped_story/main/screenshots/summary_card.webp" width="300" alt="A white summary card dealing in under confetti cannons, with top moments, stats and a share button.">
</p>

<p align="center">
  <a href="https://bibekmsd.github.io/wrapped_story/"><b>▶ Try the live web demo</b></a>
</p>

<sub>Media rendered from the real widgets and shader by
[`tool/media`](https://github.com/bibekmsd/wrapped_story/tree/main/tool/media).</sub>

## Features

- **Any content on any slide.** Text-only, full-bleed image (Ken Burns pan
  and zoom with a scrim), full-screen video, or mixed media: a looping
  video background, a photo sticker, animated type, confetti and a button,
  all on one slide.
- **Story navigation.** Segmented progress bars, tap right or left, swipe,
  arrow keys, hold to pause, an overview grid to jump anywhere, toasts.
- **One pause-aware clock.** Holding the screen (or Space, or the app going
  to the background) freezes progress, the shader, dust, confetti, entrance
  animations, video and soundtrack together, and resumes them together.
- **Topographic glow shader.** Contour bands of colour climb in from the
  edges and measure your content so they never cover the text. Four
  palettes or your own, crossfading per slide, with a gradient fallback.
- **Confetti.** Paper that shoots from the bottom corners, rains from the
  top or bursts from a button, and fades back behind your text.
- **Kinetic typography kit.** Word-by-word and letter-by-letter reveals,
  rise, slide and pop-ins, slot-machine digit reels, count-ups, diagonal
  sheen, gleaming gradient text and path drawing.
- **Shareable summary card** and `captureCurrentSlide()` PNG export.
- **Analytics hooks.** Slide viewed, slide changed with dwell time,
  completed, dropped off, actions from buttons.
- **Video that behaves.** Buffering holds the progress bar, a slide can last
  exactly as long as its video, mute is built in, players are released when
  a slide leaves so no audio leaks.
- **Accessible.** Reduce motion is respected everywhere, screen reader
  labels for slides and controls, right-to-left mirroring, keyboard support.

## Platform support

| Android | iOS | Web | Wasm | macOS | Windows | Linux |
| :-----: | :-: | :-: | :--: | :---: | :-----: | :---: |
| ✅ | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ |

The core is pure Dart with no `dart:io` and no `dart:html`. The shader runs on
Impeller, Skia and the web's CanvasKit and Skwasm renderers; elsewhere the
gradient fallback takes over. Video works wherever your video adapter does.

## Core and companion

| Package | What it adds | Dependencies |
| --- | --- | --- |
| `wrapped_story` | Stories, slides, glow shader, confetti, motion kit, presets, capture | Flutter only |
| [`wrapped_story_video`](https://pub.dev/packages/wrapped_story_video) | `VideoPlayerWrappedAdapter` for video slides | `video_player` |

Video and audio come in through two small interfaces,
`WrappedVideoAdapter` and `WrappedAudioAdapter`, so you can use
`video_player`, `media_kit`, `just_audio` or anything else.

## Getting started

```sh
flutter pub add wrapped_story
```

```dart
import 'package:wrapped_story/wrapped_story.dart';

WrappedStoryView(
  slides: [
    WrappedSlide(
      id: 'intro',
      title: 'Your year',
      builder: (context, slide) => RevealWordByWord(
        'This was | your year',
        style: WrappedTheme.of(context).headingStyle(44),
      ),
    ),
  ],
  onCompleted: () => Navigator.of(context).pop(),
)
```

The story fills the space it is given and shows a 9:16 frame laid out on a
405 × 720 design grid: edge to edge on phones, a rounded card on desktop and
web. Design every slide in those units and it scales to fit.

## Four kinds of slide

### 1. Shader glow and kinetic typography

```dart
WrappedSlide(
  id: 'intro',
  title: 'Your 2026, unfolded',
  duration: const WrappedDuration.manual(),
  cues: const [WrappedCue.kick(Duration(milliseconds: 2900))],
  builder: (context, slide) {
    final theme = WrappedTheme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        RevealUp(
          child: Text('YOUR 2026 · UNFOLDED', style: theme.eyebrowStyle),
        ),
        RevealWordByWord(
          '2026 was the year | your plans | turned into',
          style: theme.headingStyle(40),
          delay: const Duration(milliseconds: 200),
        ),
        GleamText('Reality', style: theme.headingStyle(63)),
        const WrappedButton(
          label: 'Tap to begin',
          style: WrappedButtonStyle.text,
          next: true,
        ),
      ],
    );
  },
)
```

`|` breaks the line. Every delay is measured on the slide's own clock, which
starts when the slide is shown and stops while the story is paused.

### 2. Image with Ken Burns and a scrim

```dart
WrappedSlide.image(
  id: 'summit',
  title: 'Highest point',
  image: const NetworkImage('https://example.com/summit.jpg'),
  kenBurns: const KenBurns(endScale: 1.2),
  builder: (context, slide) => RevealWordByWord(
    '3,140 m above | everything else',
    style: WrappedTheme.of(context).headingStyle(40),
  ),
)
```

The next slide's images are precached while this one plays. Add
`loadingBuilder` and `errorBuilder` for your own states, and
`preloadImages` for images inside your content.

### 3. Video with `wrapped_story_video`

```dart
import 'package:wrapped_story_video/wrapped_story_video.dart';

WrappedStoryView(
  videoAdapter: const VideoPlayerWrappedAdapter(),
  slides: [
    WrappedSlide.video(
      id: 'best-moment',
      title: 'Your best moment',
      video: const WrappedVideoSource.network(
        'https://example.com/moment.mp4',
      ),
      // The slide lasts as long as the video (the default).
      duration: const WrappedDuration.matchVideo(),
    ),
  ],
)
```

The video plays and pauses with the story, the footer gets a mute button,
the progress bar waits while it buffers, and the player is disposed when the
slide leaves. Use `WrappedVideo` to put a video anywhere inside a slide.

### 4. Mixed media summary card with confetti and PNG share

```dart
WrappedStoryView(
  controller: controller,
  onShare: (slide, controller) async {
    final png = await controller.captureCurrentSlide(pixelRatio: 3);
    if (png != null) await shareBytes(png); // share_plus, for example
  },
  slides: [
    WrappedSlide(
      id: 'summary',
      title: 'Your 2026, wrapped',
      duration: const WrappedDuration.manual(),
      background: const WrappedBackground.video(
        WrappedVideoSource.asset('assets/loop.mp4', looping: true),
      ),
      cues: const [
        WrappedCue.cannons(Duration(milliseconds: 1300)),
        WrappedCue.rain(Duration(milliseconds: 2300)),
      ],
      builder: (context, slide) => const WrappedSummaryCardSlide(
        eyebrow: 'YOUR 2026, WRAPPED',
        headline: 'The Fearless Explorer',
        highlights: [WrappedListItem(title: 'First marathon')],
        stats: [WrappedSummaryStat('Minutes', '48,210')],
        tiles: [WrappedSummaryTile(label: 'MY WORD', value: 'Rise')],
        shareLabel: 'Share my 2026',
      ),
    ),
  ],
)
```

Want the card to tilt and shine in 3D? Wrap it with
[`tilt_shine_card`](https://pub.dev/packages/tilt_shine_card):

```dart
WrappedSummaryCardSlide(
  headline: 'The Fearless Explorer',
  cardBuilder: (context, card) => TiltShineCard(
    shine: const ShineConfig.holographic(intensity: 0.4),
    child: card,
  ),
)
```

## Building blocks

| Widget | What it does |
| --- | --- |
| `RevealWordByWord`, `RevealCharByChar` | Text that rises in, unblurring, word or letter at a time |
| `RevealUp`, `RevealSlide`, `RevealPop` | Any widget rising, sliding or popping in |
| `DigitReel`, `AnimatedCountUp` | Slot-machine reels and count-ups |
| `DiagonalSheen`, `GleamText` | A sweep of light, gleaming gradient text |
| `AnimatedPathDraw` | Strokes a `Path` from start to end |
| `WrappedImage`, `WrappedVideo` | Ken Burns images and story-aware video anywhere |
| `WrappedButton` | Sends actions, bursts confetti, goes next |
| `WrappedBigStatSlide`, `WrappedTopListSlide`, `WrappedSummaryCardSlide` | Ready-made slides |
| `TopoGlowBackground`, `ParticleLayer` | The glow and confetti, usable on their own |

Your own widgets can follow the story's clock too: extend
`WrappedMotionState`, or listen to `WrappedSlideScope.of(context).clock`.

## Controller and analytics

```dart
final controller = WrappedController();

controller.next();             // previous(), jumpTo(3)
controller.pause();            // resume(), hold(true)
controller.toggleMute();
controller.cannons(120);       // rain(), burstFrom(context), kick()
controller.emit('checkout', payload: 'sku-42');
controller.showToast('Saved');
final png = await controller.captureCurrentSlide();
```

```dart
WrappedStoryView(
  onSlideViewed: (index, id) => log('viewed', id),
  onSlideChanged: (index, id, previousDwell) => log('dwell', previousDwell),
  onCompleted: () => log('completed'),
  onDroppedOff: (lastIndex, id) => log('dropped off', id),
  onAction: (action) => router.handle(action.name, action.payload),
  slides: slides,
)
```

`controller.lastNavigation` tells you whether a change came from a tap,
swipe, key, the overview grid, the timer or your code.

## Theming

```dart
WrappedTheme(
  glowPalette: TopoGlowPalette.ocean,   // ember, ocean, aurora, mono
  headingFontFamily: 'Fraunces',
  fontFamily: 'Inter',
  highlightColor: const Color(0xFF1ED760),
  chrome: const WrappedChromeTheme(showShareButton: false),
  gestures: const WrappedGestureConfig(holdDelay: Duration(milliseconds: 200)),
  labels: const WrappedLabels(next: 'Weiter', previous: 'Zurück'),
)
```

Give a single slide its own glow with
`WrappedBackground.glow(palette: TopoGlowPalette.aurora)`; the colours
crossfade as the story moves.

## Swipe down to close

Pass `onDismissed` and the viewer can drag the story down to close it,
like an Instagram story. While dragged it pauses and hides its controls;
let go short of the threshold and it springs back and plays on.

```dart
WrappedStoryView(
  slides: slides,
  fit: WrappedFrameFit.fill,
  onDismissed: () => Navigator.of(context).pop(),
  theme: const WrappedTheme(
    gestures: WrappedGestureConfig(
      dismissStyle: WrappedDismissStyle.card, // card, slide, fade, zoom
      dismissThreshold: 120,                  // px to close when let go
      dismissVelocity: 800,                   // px/s fling that always closes
    ),
  ),
)
```

For any other motion, `dismissTransitionBuilder` gets the drag offset and
progress (0 to 1) and returns the story moved however you like. Turn the
gesture off with `WrappedGestureConfig(enableSwipeToDismiss: false)`.

## Your own share button and footer

The story never shares by itself: `onShare` hands you the controller, and
you send `controller.captureCurrentSlide()` with any package you like
(`share_plus`, your own platform channel, an upload). The buttons are yours
to replace too:

```dart
WrappedStoryView(
  slides: slides,
  onShare: (slide, controller) async {
    final png = await controller.captureCurrentSlide(pixelRatio: 3);
    if (png != null) await myShare(png);
  },
  // Just the share button: your label, icon and style.
  shareButtonBuilder: (context, share) =>
      FilledButton.icon(onPressed: share, icon: const Icon(Icons.ios_share), label: const Text('Send')),
  // Or the whole footer: overview, mute and share.
  footerBuilder: (context, details) => MyFooter(
    onShare: details.shareable ? details.controller.share : null,
    page: '${details.index + 1} / ${details.count}',
  ),
  // Hide what you do not need.
  theme: const WrappedTheme(
    chrome: WrappedChromeTheme(showOverviewButton: false),
  ),
)
```

## Accessibility and performance

- With the platform's **reduce motion** setting on, the glow shows a still
  frame, text and numbers appear at once and no confetti flies. Opt out with
  `respectReducedMotion: false`.
- Screen readers hear each slide as "Slide 3 of 9: Title" plus its text, and
  get labelled previous and next zones and controls. Text reveals are read
  as whole sentences.
- Tap zones, swipes and arrow keys mirror for right-to-left languages.
- The glow, dust and confetti paint in their own layers from one ticker
  without rebuilding your slides. Motion widgets stop rebuilding once they
  settle.

## Non-goals

- **Not a social stories feed.** No user rings, replies or uploading; it
  plays one story you build.
- **No bundled video or audio player.** Bring one through an adapter.
- **No server or data layer.** You compute the year's numbers; the package
  presents them.
- **No video export.** Capture slides as PNG; record screen video with
  platform tools.

## Testing your story

The story animates continuously, so `pumpAndSettle` never settles. Use
`tester.pump(duration)` in small steps (frames longer than 50 ms are
clamped, so one long pump does not move the story far).

## Next steps

- Run the [example](https://github.com/bibekmsd/wrapped_story/tree/main/example): every slide type in one story.
- Read the [API reference](https://pub.dev/documentation/wrapped_story/latest/).
- Try the [live web demo](https://bibekmsd.github.io/wrapped_story/).
- Add video with [`wrapped_story_video`](https://pub.dev/packages/wrapped_story_video).
- Report bugs or ask for features on [GitHub](https://github.com/bibekmsd/wrapped_story/issues).

## License

MIT. See [LICENSE](LICENSE). Issues and pull requests are welcome on
[GitHub](https://github.com/bibekmsd/wrapped_story/issues).
