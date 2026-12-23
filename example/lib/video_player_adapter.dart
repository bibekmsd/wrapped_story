import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:video_player/video_player.dart';
import 'package:wrapped_story/wrapped_story.dart';

/// A minimal [WrappedVideoAdapter] on top of `video_player`.
///
/// In your app, add `wrapped_story_video` instead: it is this adapter plus
/// device files (guarded for the web) and more careful error handling.
/// Shown in full here to make the point that any player fits.
class VideoPlayerAdapter extends WrappedVideoAdapter {
  /// Creates the adapter.
  const VideoPlayerAdapter();

  @override
  WrappedVideoController create(WrappedVideoSource source) {
    final controller = switch (source.type) {
      WrappedMediaSourceType.network => VideoPlayerController.networkUrl(
        Uri.parse(source.location),
        httpHeaders: source.headers,
      ),
      WrappedMediaSourceType.asset => VideoPlayerController.asset(
        source.location,
        package: source.package,
      ),
      WrappedMediaSourceType.file => throw UnsupportedError(
        'Use wrapped_story_video for device files.',
      ),
    };
    return _Controller(controller, looping: source.looping);
  }
}

class _Controller implements WrappedVideoController {
  _Controller(this._player, {required this.looping}) {
    _player.addListener(_onChange);
  }

  final VideoPlayerController _player;
  final bool looping;
  final ValueNotifier<bool> _buffering = ValueNotifier<bool>(false);
  final ValueNotifier<bool> _ready = ValueNotifier<bool>(false);
  final ValueNotifier<Object?> _error = ValueNotifier<Object?>(null);

  void _onChange() {
    final v = _player.value;
    _buffering.value = v.isBuffering;
    _ready.value = v.isInitialized;
    if (v.hasError) _error.value = v.errorDescription ?? 'Video error';
  }

  @override
  Future<void> initialize() async {
    await _player.initialize();
    await _player.setLooping(looping);
  }

  @override
  Future<void> play() => _player.play();

  @override
  Future<void> pause() => _player.pause();

  @override
  Future<void> seekTo(Duration position) => _player.seekTo(position);

  @override
  Future<void> setVolume(double volume) => _player.setVolume(volume);

  @override
  ValueListenable<bool> get isBuffering => _buffering;

  @override
  ValueListenable<bool> get isReady => _ready;

  @override
  ValueListenable<Object?> get error => _error;

  @override
  Duration? get duration =>
      _player.value.isInitialized ? _player.value.duration : null;

  @override
  Duration get position => _player.value.position;

  @override
  double? get aspectRatio =>
      _player.value.isInitialized ? _player.value.aspectRatio : null;

  @override
  Widget buildView(BuildContext context) => VideoPlayer(_player);

  @override
  Future<void> dispose() async {
    _player.removeListener(_onChange);
    await _player.dispose();
    _buffering.dispose();
    _ready.dispose();
    _error.dispose();
  }
}
