/// Spotify Wrapped-style, year-in-review tap-through stories for Flutter:
/// text, image, video and mixed-media slides in a 9:16 frame, with a shader
/// glow, confetti, kinetic typography and shareable card export.
///
/// Start with [WrappedStoryView] and a list of [WrappedSlide]s. Everything
/// in the story follows one pause-aware clock, so holding the screen
/// freezes progress, glow, confetti, animations and video together.
///
/// The core has no dependencies beyond Flutter's widgets layer. Video comes
/// from an adapter such as the one in `wrapped_story_video`.
library;

export 'src/adapters/wrapped_audio_adapter.dart' show WrappedAudioAdapter;
export 'src/adapters/wrapped_video_adapter.dart'
    show WrappedVideoAdapter, WrappedVideoController;
export 'src/controller/wrapped_controller.dart' show WrappedController;
export 'src/effects/particle_layer.dart' show ParticleController, ParticleLayer;
export 'src/effects/topo_glow_background.dart'
    show TopoGlowBackground, TopoGlowController;
export 'src/models/wrapped_action.dart'
    show WrappedAction, WrappedNavigationCause;
export 'src/models/wrapped_duration.dart'
    show WrappedDuration, WrappedDurationKind;
export 'src/models/wrapped_media.dart'
    show
        KenBurns,
        WrappedBackground,
        WrappedBackgroundKind,
        WrappedLayerBuilder,
        WrappedMediaSource,
        WrappedMediaSourceType,
        WrappedVideoSource;
export 'src/models/wrapped_slide.dart'
    show WrappedCue, WrappedCueKind, WrappedSlide, WrappedSlideBuilder;
export 'src/models/wrapped_theme.dart'
    show
        TopoGlowPalette,
        WrappedChromeTheme,
        WrappedDismissStyle,
        WrappedGestureConfig,
        WrappedLabels,
        WrappedTheme;
export 'src/motion/motion_state.dart' show WrappedCurves, WrappedMotionState;
export 'src/motion/number_reel.dart'
    show AnimatedCountUp, CountUpFormatter, DigitReel;
export 'src/motion/path_draw.dart' show AnimatedPathDraw;
export 'src/motion/reveal_text.dart'
    show RevealCharByChar, RevealPop, RevealSlide, RevealUp, RevealWordByWord;
export 'src/motion/sheen.dart' show DiagonalSheen, GleamText;
export 'src/presets/wrapped_big_stat_slide.dart'
    show WrappedBigStatSlide, WrappedStatStyle;
export 'src/presets/wrapped_summary_card_slide.dart'
    show WrappedSummaryCardSlide, WrappedSummaryStat, WrappedSummaryTile;
export 'src/presets/wrapped_top_list_slide.dart'
    show WrappedListItem, WrappedTopListSlide;
export 'src/widgets/size_reporter.dart' show SizeReporter;
export 'src/widgets/wrapped_chrome.dart'
    show
        WrappedButton,
        WrappedButtonStyle,
        WrappedFooterBuilder,
        WrappedFooterDetails,
        WrappedGlyph,
        WrappedIcon,
        WrappedShareButtonBuilder;
export 'src/widgets/wrapped_frame.dart'
    show WrappedFrame, WrappedFrameFit, WrappedFrameGeometry;
export 'src/widgets/wrapped_media_view.dart' show WrappedImage, WrappedVideo;
export 'src/widgets/wrapped_progress_bars.dart' show WrappedProgressBars;
export 'src/widgets/wrapped_scope.dart'
    show
        WrappedClock,
        WrappedSlideContext,
        WrappedSlideScope,
        WrappedStoryScope;
export 'src/widgets/wrapped_story_view.dart'
    show
        WrappedDismissTransitionBuilder,
        WrappedDroppedOffCallback,
        WrappedShareCallback,
        WrappedSlideChangedCallback,
        WrappedSlideViewedCallback,
        WrappedStoryView;
