import 'package:audio_service/audio_service.dart';
import 'media_session_bridge.dart';

class MediaSessionHandler extends BaseAudioHandler {
  MediaSessionHandler() {
    playbackState.add(PlaybackState(
      processingState: AudioProcessingState.idle,
      controls: [
        MediaControl.skipToPrevious,
        MediaControl.play,
        MediaControl.skipToNext,
        MediaControl.stop,
      ],
      androidCompactActionIndices: const [0, 1, 2],
    ));
  }

  @override
  Future<void> play() async {
    MediaSessionBridge.onPlay?.call();
  }

  @override
  Future<void> pause() async {
    MediaSessionBridge.onPause?.call();
  }

  @override
  Future<void> skipToNext() async {
    MediaSessionBridge.onNext?.call();
  }

  @override
  Future<void> skipToPrevious() async {
    MediaSessionBridge.onPrevious?.call();
  }

  @override
  Future<void> seek(Duration position) async {
    MediaSessionBridge.onSeek?.call(position);
  }

  @override
  Future<void> stop() async {
    MediaSessionBridge.onStop?.call();
    await super.stop();
  }

  void updateNowPlaying({
    required String id,
    required String title,
    required bool isLive,
    required bool playing,
    Duration? position,
    Duration? duration,
  }) {
    mediaItem.add(MediaItem(
      id: id,
      title: title,
      artist: isLive ? 'Ao Vivo' : '',
      duration: duration,
      isLive: isLive,
    ));

    final currentState = playbackState.value;
    playbackState.add(currentState.copyWith(
      processingState: AudioProcessingState.ready,
      playing: playing,
      controls: [
        MediaControl.skipToPrevious,
        playing ? MediaControl.pause : MediaControl.play,
        MediaControl.skipToNext,
        MediaControl.stop,
      ],
      systemActions: isLive ? const {} : const {MediaAction.seek},
      androidCompactActionIndices: const [0, 1, 2],
      updatePosition: position ?? currentState.updatePosition,
    ));
  }
}
