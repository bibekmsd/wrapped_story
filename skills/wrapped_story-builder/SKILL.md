---
name: wrapped_story-builder
description: Build year-in-review / Spotify Wrapped-style tap-through stories in Flutter with the wrapped_story package. Use when creating or editing WrappedStoryView decks, WrappedSlide content (text, image, video, mixed media), glow palettes, confetti cues, motion widgets, video adapters, share/PNG capture or analytics callbacks.
---

# Building stories with wrapped_story

## Shape of a story

```dart
import 'package:wrapped_story/wrapped_story.dart';

WrappedStoryView(
  controller: controller,            // optional WrappedController
  theme: const WrappedTheme(),       // palette, fonts, chrome, labels
  videoAdapter: const VideoPlayerWrappedAdapter(), // wrapped_story_video
  slides: [ /* WrappedSlide... */ ],
  onSlideViewed: (index, id) {},
  onSlideChanged: (index, id, previousDwell) {},
  onCompleted: () {},
  onDroppedOff: (lastIndex, id) {},
  onAction: (action) {},             // from WrappedButton(action: ...)
  onShare: (slide, controller) async {
    final png = await controller.captureCurrentSlide(pixelRatio: 3);
  },
)
```

The view must sit under a `Directionality` and `MediaQuery` (any app widget).

## Rules for slides

- Every slide needs a unique, stable `id` (analytics) and a short `title`
  (overview grid and screen readers).
- Design content in **405 × 720 design units**. Content is centred between
  the progress bars and the footer; return a `Column` with
  `mainAxisSize: MainAxisSize.min` so it can be measured and the glow keeps
  clear of it. Use `overlayBuilder` + `Stack`/`Positioned` for stickers.
- Read styles from `WrappedTheme.of(context)`: `headingStyle(size)`,
  `eyebrowStyle`, `bodyStyle`, `labelStyle`, `highlightColor`.
- Durations: `WrappedDuration.fixed(...)` (default 7 s), `.manual()` for
  title cards or slides with buttons, `.matchVideo()` for video slides.
- Timed effects go in `cues`, never in `Timer`s:
  `WrappedCue.kick(at)`, `.cannons(at, count:)`, `.rain(at)`,
  `.call(at, (controller) {...})`. Cues follow the pause-aware clock.

## Content patterns

| Want | Use |
| --- | --- |
| Shader + kinetic text | default `WrappedBackground.glow()`, `RevealWordByWord`, `GleamText` |
| Photo | `WrappedSlide.image(image:, kenBurns:, builder:)` |
| Video | `WrappedSlide.video(video: WrappedVideoSource.network(url))` + adapter |
| Video sticker | `WrappedVideo(source: ...)` inside content or overlay |
| Big number | `WrappedBigStatSlide` or `AnimatedCountUp` / `DigitReel` |
| Ranked list | `WrappedTopListSlide(items: [WrappedListItem(...)])` |
| Closing card | `WrappedSummaryCardSlide`, share via `controller.share()` |
| Button | `WrappedButton(label:, action:, burst:, next:)` |
| Per-slide colours | `WrappedBackground.glow(palette: TopoGlowPalette.ocean)` |

`|` inside `RevealWordByWord` / `RevealCharByChar` text breaks the line.

## Motion and accessibility

- All motion widgets take `delay` / `duration` as `Duration`s measured from
  when the slide appears; stagger delays by 100–400 ms for rhythm.
- Never use `AnimationController`s inside slides for entrance motion; extend
  `WrappedMotionState` (implement `settlesAt` and `buildMotion`, use
  `progress(delay, duration)` and `loop(period)`) so hold-to-pause and
  reduce motion work.
- Reduce motion is handled automatically; do not add confetti or loops
  outside cues and the provided widgets.
- Give images `semanticLabel`s and `AnimatedPathDraw` a `semanticsLabel`
  when they carry meaning.

## Video and audio

- Core has no video dependency. Add `wrapped_story_video` and pass
  `VideoPlayerWrappedAdapter()`, or implement `WrappedVideoAdapter` /
  `WrappedVideoController` for another player.
- Looping videos do not report a length; give `matchVideo` a `fallback`.
- Soundtracks: implement `WrappedAudioAdapter`; set `WrappedSlide.audio`.

## Testing

`WrappedStoryView` ticks forever: never `pumpAndSettle`. Pump in ≤ 50 ms
steps (`for (...) await tester.pump(const Duration(milliseconds: 16));`).
Drive it with `WrappedController` (`next`, `hold`, `jumpTo`) and assert on
`controller.index`, `controller.progress.value` and callbacks.
