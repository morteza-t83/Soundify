import 'dart:async';

import 'package:flutter/services.dart';

import 'package:just_audio/just_audio.dart' hide PlaybackEvent;
import 'package:just_audio_background/just_audio_background.dart';

import '../../../core/models/track.dart';
import '../../../core/models/equalizer_preset.dart';
import 'playback_engine.dart';

class JustAudioPlaybackEngine implements PlaybackEngine {
  final _player = AudioPlayer();
  final _events = StreamController<PlaybackEvent>.broadcast();
  final _subscriptions = <StreamSubscription<dynamic>>[];
  int _generation = 0;
  int? _requestId;
  bool _disposed = false;
  bool _loading = false;

  @override
  Stream<PlaybackEvent> get events => _events.stream;

  void _emit(
    int requestId, {
    bool failed = false,
    bool audioSessionChanged = false,
  }) {
    if (_disposed || _loading || requestId != _requestId) return;
    _events.add(
      PlaybackEvent(
        requestId: requestId,
        audioSessionChanged: audioSessionChanged,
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
        queueIndex: _player.currentIndex,
      ),
    );
  }

  @override
  Future<void> load(
    Track track, {
    required int requestId,
    List<Track>? queue,
    int? startIndex,
  }) async {
    _loading = true;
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
      _player.androidAudioSessionIdStream.listen((id) {
        if (id != null && id != 0) _emit(requestId, audioSessionChanged: true);
      }),
      _player.currentIndexStream.listen((_) => _emit(requestId)),
      _player.playerStateStream.listen((_) => _emit(requestId)),
      _player.positionStream.listen((_) => _emit(requestId)),
      _player.durationStream.listen((_) => _emit(requestId)),
      _player.errorStream.listen((_) => _emit(requestId, failed: true)),
    ]);
    await _player.setAudioSources(
      (queue ?? [track])
          .map(
            (item) => AudioSource.uri(
              Uri.parse(item.streamUrl),
              tag: MediaItem(
                id: item.id,
                title: item.title,
                artist: item.artist,
                album: item.album,
                duration: item.duration,
                artUri: item.coverUrl.isEmpty
                    ? null
                    : Uri.tryParse(item.coverUrl),
              ),
            ),
          )
          .toList(),
      initialIndex: startIndex ?? 0,
      initialPosition: Duration.zero,
    );
    if (_disposed || generation != _generation) return;
    _loading = false;
    _emit(requestId);
  }

  static const _equalizerChannel = MethodChannel('soundify/equalizer');

  @override
  Future<bool> setEqualizerPreset(EqualizerPreset preset) async {
    final sessionId = _player.androidAudioSessionId;
    if (_disposed || sessionId == null || sessionId == 0) return false;
    try {
      return await _equalizerChannel.invokeMethod<bool>('apply', {
            'sessionId': sessionId,
            'preset': preset.name,
            'frequencies': EqualizerPreset.frequencies,
            'gains': preset.gains,
          }) ??
          false;
    } catch (_) {
      return false;
    }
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
    try {
      await _equalizerChannel.invokeMethod<void>('release');
    } catch (_) {}
    await _player.dispose();
    await _events.close();
  }
}
