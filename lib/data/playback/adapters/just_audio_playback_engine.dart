import 'dart:async';

import 'package:just_audio/just_audio.dart' hide PlaybackEvent;

import '../../../core/models/track.dart';
import 'playback_engine.dart';

class JustAudioPlaybackEngine implements PlaybackEngine {
  final _player = AudioPlayer();
  final _events = StreamController<PlaybackEvent>.broadcast();
  final _subscriptions = <StreamSubscription<dynamic>>[];
  int _generation = 0;
  int? _requestId;
  bool _disposed = false;

  @override
  Stream<PlaybackEvent> get events => _events.stream;

  void _emit(int requestId, {bool failed = false}) {
    if (_disposed || requestId != _requestId) return;
    _events.add(
      PlaybackEvent(
        requestId: requestId,
        phase: failed
            ? PlaybackPhase.failed
            : switch (_player.processingState) {
                ProcessingState.idle ||
                ProcessingState.loading ||
                ProcessingState.buffering => PlaybackPhase.loading,
                ProcessingState.ready => PlaybackPhase.ready,
                ProcessingState.completed => PlaybackPhase.completed,
              },
        playing: _player.playing,
        position: _player.position,
        duration: _player.duration,
      ),
    );
  }

  @override
  Future<void> load(Track track, {required int requestId}) async {
    final generation = ++_generation;
    _requestId = null;
    final subscriptions = List.of(_subscriptions);
    _subscriptions.clear();
    for (final subscription in subscriptions) {
      await subscription.cancel();
    }
    if (_disposed || generation != _generation) return;
    await _player.stop();
    if (_disposed || generation != _generation) return;
    _requestId = requestId;
    _subscriptions.addAll([
      _player.playerStateStream.listen((_) => _emit(requestId)),
      _player.positionStream.listen((_) => _emit(requestId)),
      _player.durationStream.listen((_) => _emit(requestId)),
      _player.errorStream.listen((_) => _emit(requestId, failed: true)),
    ]);
    await _player.setUrl(track.streamUrl, initialPosition: Duration.zero);
  }

  @override
  Future<void> play() async {
    final requestId = _requestId;
    if (_disposed || requestId == null) return;
    unawaited(
      _player.play().catchError((Object error) {
        if (error is! PlayerInterruptedException) {
          _emit(requestId, failed: true);
        }
      }),
    );
  }

  @override
  Future<void> pause() => _player.pause();

  @override
  Future<void> seek(Duration position) => _player.seek(position);

  @override
  Future<void> stop() {
    ++_generation;
    _requestId = null;
    return _player.stop();
  }

  @override
  Future<void> dispose() async {
    _disposed = true;
    ++_generation;
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
    await _player.dispose();
    await _events.close();
  }
}
