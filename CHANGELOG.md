## 0.1.2

* Swipe down to close: `WrappedStoryView.onDismissed`. The story pauses
  and hides its controls while dragged, and springs back when let go short.
  Off unless `onDismissed` is set, so existing stories are unchanged.
* Choose the close animation with `WrappedGestureConfig.dismissStyle`
  (`card`, `slide`, `fade`, `zoom`) or draw your own with
  `WrappedStoryView.dismissTransitionBuilder`. Tune it with
  `dismissThreshold` and `dismissVelocity`, or turn it off with
  `enableSwipeToDismiss: false`.
* Your own share button with `WrappedStoryView.shareButtonBuilder`, or the
  whole footer with `WrappedStoryView.footerBuilder`
  (`WrappedFooterDetails` carries the controller, index, count,
  `shareable` and `hasSound`).

## 0.1.1

* README: removed the placeholder demo video link; the live web demo link
  remains.

## 0.1.0

* First release.
* `WrappedStoryView`: tap-through, year-in-review stories in a responsive
  9:16 frame on a 405 × 720 design grid. Tap zones (mirrored for
  right-to-left), swipes, arrow keys, hold or Space to pause, segmented
  progress bars, overview grid, toasts and share and mute buttons.
* One pause-aware ticker drives progress, the glow, dust, confetti,
  entrance animations, video and soundtrack, so holding the screen, the
  overview grid or the app going to the background freezes them together.
* `WrappedSlide` with any content: shader glow, colour, gradient, image
  (Ken Burns and scrim), video or your own background; content measured so
  the glow stays clear of it; an overlay layer for stickers; timed
  `WrappedCue`s for kicks, confetti and callbacks. `WrappedSlide.image` and
  `WrappedSlide.video` shortcuts.
* `WrappedDuration.fixed`, `.manual` and `.matchVideo`; buffering video
  holds the progress bar.
* `TopoGlowBackground`: topographic contour glow fragment shader with four
  palettes (`ember`, `ocean`, `aurora`, `mono`), per-slide palette
  crossfades and a gradient fallback.
* `ParticleLayer`: gold dust and paper confetti from cannons, rain and
  bursts, fading back behind content.
* Motion kit: `RevealWordByWord`, `RevealCharByChar`, `RevealUp`,
  `RevealSlide`, `RevealPop`, `DigitReel`, `AnimatedCountUp`,
  `DiagonalSheen`, `GleamText` and `AnimatedPathDraw`, and
  `WrappedMotionState` for your own.
* Presets: `WrappedBigStatSlide`, `WrappedTopListSlide` and
  `WrappedSummaryCardSlide`.
* `WrappedController`: navigation, pause, hold, mute, confetti, actions,
  toasts and `captureCurrentSlide()` PNG export.
* Analytics callbacks: `onSlideViewed`, `onSlideChanged` with dwell time,
  `onCompleted`, `onDroppedOff`, `onAction` and `onShare`.
* `WrappedVideoAdapter` and `WrappedAudioAdapter` interfaces; video comes
  from the companion package `wrapped_story_video`.
* Reduce motion, screen reader labels, keyboard support and right-to-left
  layouts.
* No dependencies beyond Flutter's widgets layer.
