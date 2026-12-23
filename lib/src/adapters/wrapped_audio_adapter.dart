import '../models/wrapped_media.dart';
import '../models/wrapped_slide.dart';

/// A soundtrack player, for music under the whole story or per slide.
///
/// The core package plays no sound itself. Implement this with the audio
/// package you already use (`just_audio`, `audioplayers`, ...) and pass it
/// to `WrappedStoryView.audioAdapter`. The story then keeps the music in
/// step with the viewer:
///
/// * [onSlide] when a slide becomes current, with its `WrappedSlide.audio`.
/// * [pause] and [resume] when the viewer holds the screen, opens the
///   overview grid or leaves the app.
/// * [setMuted] when the mute button is pressed.
/// * [setDucked] while a slide with an unmuted video plays, so the
///   soundtrack can drop under the video's own sound.
/// * [dispose] when the story is removed.
///
/// Every method may be called before an earlier call's future completes.
abstract class WrappedAudioAdapter {
  /// Const constructor for subclasses.
  const WrappedAudioAdapter();

  /// Slide [index] became current. [source] is its `WrappedSlide.audio`,
  /// which may be `null`: keep playing the current track, or stop, as your
  /// story needs.
  Future<void> onSlide(
    int index,
    WrappedSlide slide,
    WrappedMediaSource? source,
  );

  /// The story paused.
  Future<void> pause();

  /// The story resumed.
  Future<void> resume();

  /// The viewer muted or unmuted the story.
  Future<void> setMuted(bool muted);

  /// Whether to lower the soundtrack under a video's sound.
  Future<void> setDucked(bool ducked);

  /// The story was removed. Stop and release the player.
  Future<void> dispose();
}
