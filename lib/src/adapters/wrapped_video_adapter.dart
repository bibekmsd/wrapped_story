import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../models/wrapped_media.dart';

/// A video player as the story sees it.
///
/// The core package has no video dependency. An adapter, such as the one
/// in `wrapped_story_video` (built on `video_player`), wraps a real player
/// in this interface. You can write your own for `media_kit`, `better_player`
/// or a platform view.
///
/// The story calls [initialize] once, then [play], [pause], [setVolume] and
/// [seekTo] as the viewer moves, holds and mutes, and [dispose] when the
/// slide leaves. Calls may come before [initialize] completes; queue or
/// ignore them.
abstract class WrappedVideoController {
  /// Prepares the video. Completes when the first frame can be shown, or
  /// with an error the story shows through `errorBuilder`.
  Future<void> initialize();

  /// Starts or resumes playback.
  Future<void> play();

  /// Pauses playback.
  Future<void> pause();

  /// Moves to [position].
  Future<void> seekTo(Duration position);

  /// Sets the volume, 0..1. The story passes 0 while muted.
  Future<void> setVolume(double volume);

  /// Whether the video is waiting for data. The story's progress bar stops
  /// while it is `true`, so slow networks do not skip past unloaded video.
  ValueListenable<bool> get isBuffering;

  /// Whether [initialize] has completed and frames can be shown.
  ValueListenable<bool> get isReady;

  /// The error that stopped the video, or `null`.
  ValueListenable<Object?> get error;

  /// The video's length, once known.
  Duration? get duration;

  /// The current playback position.
  Duration get position;

  /// The video's width divided by its height, once known.
  double? get aspectRatio;

  /// Builds the widget that shows the video's frames. The story sizes it
  /// with [BoxFit] using [aspectRatio].
  Widget buildView(BuildContext context);

  /// Stops playback and releases the player. Called once.
  Future<void> dispose();
}

/// Creates a [WrappedVideoController] for each video a story shows.
///
/// Pass one to `WrappedStoryView.videoAdapter`. Without one, video
/// backgrounds and `WrappedVideo` show their `errorBuilder`, or the glow.
abstract class WrappedVideoAdapter {
  /// Const constructor for subclasses.
  const WrappedVideoAdapter();

  /// Creates a controller for [source]. Do not initialize it; the story
  /// does that.
  WrappedVideoController create(WrappedVideoSource source);
}
