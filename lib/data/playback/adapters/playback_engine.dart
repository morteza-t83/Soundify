import '../../../core/models/equalizer_preset.dart';
import '../../../core/models/track.dart';

enum PlaybackPhase { loading, ready, completed, failed }

class PlaybackEvent {
  const PlaybackEvent({
    required this.requestId,
    required this.phase,
    this.playing = false,
    this.position = Duration.zero,
    this.duration,
    this.queueIndex,
    this.audioSessionChanged = false,
  });

  final int requestId;
  final PlaybackPhase phase;
  final bool playing;
  final Duration position;
  final Duration? duration;
  final int? queueIndex;
  final bool audioSessionChanged;
}

abstract interface class PlaybackEngine {
  Stream<PlaybackEvent> get events;
  Future<void> load(
    Track track, {
    required int requestId,
    List<Track>? queue,
    int? startIndex,
  });
  Future<bool> setEqualizerPreset(EqualizerPreset preset);
  Future<void> play();
  Future<void> pause();
  Future<void> seek(Duration position);
  Future<void> stop();
  Future<void> dispose();
}
