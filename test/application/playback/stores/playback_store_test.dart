import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:soundify/application/playback/stores/playback_store.dart';
import 'package:soundify/core/models/track.dart';
import 'package:soundify/core/models/equalizer_preset.dart';
import 'package:soundify/data/playback/adapters/playback_engine.dart';

Track track(String id) => Track(
  id: id,
  title: id,
  artist: 'Artist',
  album: 'Album',
  coverUrl: '',
  duration: const Duration(minutes: 2),
  streamUrl: 'https://example.com/$id.mp3',
  isFavorite: false,
);

void main() {
  late FakePlaybackEngine engine;
  late PlaybackStore store;
  setUp(() {
    engine = FakePlaybackEngine();
    store = PlaybackStore(engine);
  });
  tearDown(() => store.dispose());

  test('presets apply to the same player and survive track changes', () async {
    expect(store.equalizerPreset, EqualizerPreset.normal);
    await store.playQueue([track('1'), track('2')], startIndex: 0);
    expect(engine.presets, [EqualizerPreset.normal]);
    await store.selectEqualizerPreset(EqualizerPreset.rock);
    await store.next();
    expect(engine.presets.last, EqualizerPreset.rock);
    await store.selectEqualizerPreset(EqualizerPreset.pop);
    await store.selectEqualizerPreset(EqualizerPreset.normal);
    expect(store.equalizerPreset, EqualizerPreset.normal);
    expect(store.isPlaying, isTrue);
  });

  test(
    'track changes discard pending preset results and apply the chosen preset',
    () async {
      await store.playQueue([track('1'), track('2')], startIndex: 0);
      final pending = Completer<bool>();
      engine.pendingPreset = pending;
      final selection = store.selectEqualizerPreset(EqualizerPreset.rock);
      engine.pendingPreset = null;
      await store.next();
      pending.complete(false);
      await selection;
      expect(store.equalizerPreset, EqualizerPreset.rock);
      expect(store.equalizerSupported, isTrue);
      expect(engine.presets.last, EqualizerPreset.rock);
    },
  );

  test(
    'all six predefined presets apply without restarting playback',
    () async {
      await store.playQueue([track('1')], startIndex: 0);
      for (final preset in EqualizerPreset.values) {
        await store.selectEqualizerPreset(preset);
        expect(store.equalizerPreset, preset);
        expect(engine.presets.last, preset);
      }
      expect(engine.loads, hasLength(1));
      expect(engine.plays, 1);
    },
  );

  test('native audio session changes reapply the selected preset', () async {
    await store.playQueue([track('1')], startIndex: 0);
    await store.selectEqualizerPreset(EqualizerPreset.jazz);
    engine.emit(audioSessionChanged: true);
    await Future<void>.delayed(Duration.zero);
    expect(engine.presets, [
      EqualizerPreset.normal,
      EqualizerPreset.jazz,
      EqualizerPreset.jazz,
    ]);
    expect(store.equalizerPreset, EqualizerPreset.jazz);
  });

  test('unsupported effects leave playback available', () async {
    engine.equalizerSupported = false;
    await store.playQueue([track('1')], startIndex: 0);
    await store.selectEqualizerPreset(EqualizerPreset.rock);
    expect(store.equalizerSupported, isFalse);
    expect(engine.presets, [EqualizerPreset.normal]);
    expect(store.hasError, isFalse);
    expect(store.isPlaying, isTrue);
  });

  test(
    'failed effect application resets controls without failing playback',
    () async {
      await store.playQueue([track('1')], startIndex: 0);
      engine.equalizerSupported = false;
      await store.selectEqualizerPreset(EqualizerPreset.rock);
      expect(store.equalizerPreset, EqualizerPreset.normal);
      expect(store.equalizerSupported, isFalse);
      expect(store.isPlaying, isTrue);
      expect(store.hasError, isFalse);
    },
  );

  test('session clear discards a pending preset result', () async {
    await store.playQueue([track('1')], startIndex: 0);
    final pending = Completer<bool>();
    engine.pendingPreset = pending;
    final selection = store.selectEqualizerPreset(EqualizerPreset.rock);
    await store.selectEqualizerPreset(EqualizerPreset.pop);
    store.clear();
    pending.complete(true);
    await selection;
    expect(store.equalizerPreset, EqualizerPreset.normal);
    expect(store.equalizerSupported, isFalse);
    expect(store.isApplyingEqualizer, isFalse);
  });

  test(
    'snapshots loaded rows in displayed order and starts selected row',
    () async {
      final tracks = [track('3'), track('1'), track('2')];
      await store.playQueue(tracks, startIndex: 1);
      tracks.clear();
      expect(store.queue.map((track) => track.id), ['3', '1', '2']);
      expect(store.currentTrack?.id, '1');
      expect(engine.loads.single.streamUrl, 'https://example.com/1.mp3');
      expect(store.isPlaying, isTrue);
      expect(engine.queue?.map((track) => track.id), ['3', '1', '2']);
      expect(engine.startIndex, 1);
      expect(() => store.queue.clear(), throwsUnsupportedError);
    },
  );

  test(
    'rejects invalid selection without replacing an existing queue',
    () async {
      await store.playQueue([track('1')], startIndex: 0);
      expect(() => store.playQueue([], startIndex: 0), throwsRangeError);
      expect(store.currentTrack?.id, '1');
    },
  );

  test(
    'play pause and seek share the same engine and observed position',
    () async {
      await store.playQueue([track('1')], startIndex: 0);
      await store.pause();
      engine.emit(playing: false, position: const Duration(seconds: 4));
      expect(store.isPlaying, isFalse);
      await store.play();
      engine.emit(
        position: const Duration(seconds: 5),
        duration: const Duration(seconds: 80),
      );
      expect(store.isPlaying, isTrue);
      expect(store.position, const Duration(seconds: 5));
      expect(store.duration, const Duration(seconds: 80));
      await store.seek(const Duration(seconds: 30));
      await store.seek(const Duration(seconds: -3));
      await store.seek(const Duration(seconds: 200));
      expect(engine.seeks, [
        const Duration(seconds: 30),
        Duration.zero,
        const Duration(seconds: 80),
      ]);
      expect(engine.pauses, 1);
      expect(engine.plays, 2);
      expect(engine.loads, hasLength(1));
    },
  );

  test(
    'background queue navigation updates the shared current track',
    () async {
      await store.playQueue([
        track('1'),
        track('2'),
        track('3'),
      ], startIndex: 0);
      engine.emit(queueIndex: 1, position: const Duration(seconds: 8));
      expect(store.currentTrack?.id, '2');
      expect(store.position, const Duration(seconds: 8));
      expect(engine.loads, hasLength(1));
      engine.emit(queueIndex: 0, playing: false);
      expect(store.currentTrack?.id, '1');
      expect(store.isPlaying, isFalse);
      await store.next();
      expect(engine.loads.last.id, '2');
    },
  );

  test(
    'background failure retains the remotely selected track for retry',
    () async {
      await store.playQueue([track('1'), track('2')], startIndex: 0);
      engine.emit(queueIndex: 1);
      engine.emit(phase: PlaybackPhase.failed);
      expect(store.currentTrack?.id, '2');
      expect(store.hasError, isTrue);
      await store.retry();
      expect(engine.loads.last.id, '2');
      expect(engine.startIndex, 1);
      expect(store.queue, hasLength(2));
    },
  );

  test('next previous and queue boundaries do not wrap', () async {
    await store.playQueue([track('1'), track('2')], startIndex: 0);
    await store.previous();
    expect(engine.loads, hasLength(1));
    await store.next();
    expect(store.currentIndex, 1);
    expect(store.hasNext, isFalse);
    await store.next();
    expect(engine.loads, hasLength(2));
    await store.previous();
    expect(store.currentIndex, 0);
    expect(store.hasPrevious, isFalse);
  });

  test(
    'completion advances once then stops at the last loaded track',
    () async {
      await store.playQueue([track('1'), track('2')], startIndex: 0);
      final first = engine.requestId;
      engine.emit(phase: PlaybackPhase.completed);
      engine.emit(requestId: first, phase: PlaybackPhase.completed);
      await Future<void>.value();
      expect(store.currentTrack?.id, '2');
      expect(engine.loads, hasLength(2));
      engine.emit(
        phase: PlaybackPhase.completed,
        position: const Duration(minutes: 2),
      );
      expect(store.isPlaying, isFalse);
      expect(store.currentTrack?.id, '2');
      expect(engine.stops, 1);
      engine.emit(phase: PlaybackPhase.completed);
      engine.emit();
      expect(store.isPlaying, isFalse);
      await store.play();
      expect(engine.loads, hasLength(3));
      expect(store.position, Duration.zero);
    },
  );

  test(
    'stream failure stops and retry restarts same item without skipping',
    () async {
      await store.playQueue([track('1'), track('2')], startIndex: 0);
      engine.emit(position: const Duration(seconds: 42));
      engine.emit(phase: PlaybackPhase.failed);
      engine.emit(phase: PlaybackPhase.completed);
      expect(store.hasError, isTrue);
      expect(store.isPlaying, isFalse);
      expect(store.queue, hasLength(2));
      expect(store.currentIndex, 0);
      expect(engine.stops, 1);
      await store.play();
      expect(engine.plays, 1);
      await store.retry();
      expect(engine.loads.map((track) => track.id), ['1', '1']);
      expect(store.position, Duration.zero);
      expect(store.hasError, isFalse);
      expect(store.isPlaying, isTrue);
    },
  );

  test('load failure is observable and retry can fail again', () async {
    engine.loadFailure = StateError('offline');
    await store.playQueue([track('1'), track('2')], startIndex: 0);
    expect(store.hasError, isTrue);
    expect(engine.plays, 0);
    await store.retry();
    expect(store.hasError, isTrue);
    expect(engine.loads.map((track) => track.id), ['1', '1']);
  });

  test('control failure preserves queue and can recover', () async {
    await store.playQueue([track('1')], startIndex: 0);
    engine.controlFailure = StateError('disconnected');
    await store.seek(const Duration(seconds: 10));
    expect(store.hasError, isTrue);
    expect(store.currentTrack?.id, '1');
    engine.controlFailure = null;
    await store.retry();
    expect(store.hasError, isFalse);
  });

  test('late load error cannot change a newer selection', () async {
    final firstLoad = Completer<void>();
    engine.pendingLoad = firstLoad;
    final first = store.playQueue([track('1')], startIndex: 0);
    final firstRequest = engine.requestId;
    engine.pendingLoad = null;
    await store.playQueue([track('2')], startIndex: 0);
    engine.emit(requestId: firstRequest, phase: PlaybackPhase.failed);
    engine.emit(requestId: firstRequest, phase: PlaybackPhase.completed);
    firstLoad.completeError(StateError('old load'));
    await first;
    expect(store.currentTrack?.id, '2');
    expect(store.hasError, isFalse);
    expect(engine.plays, 1);
    expect(engine.stops, 0);
  });

  test(
    'pause during loading prevents automatic play when loading finishes',
    () async {
      final loading = Completer<void>();
      engine.pendingLoad = loading;
      final start = store.playQueue([track('1')], startIndex: 0);
      await store.pause();
      loading.complete();
      await start;
      expect(store.isPlaying, isFalse);
      expect(store.isLoading, isFalse);
      expect(engine.plays, 0);
      await store.play();
      expect(engine.plays, 1);
    },
  );

  test(
    'clear immediately removes session state and invalidates pending work',
    () async {
      final loading = Completer<void>();
      engine.pendingLoad = loading;
      final start = store.playQueue([track('1')], startIndex: 0);
      store.clear();
      engine.emit(phase: PlaybackPhase.failed);
      loading.complete();
      await start;
      expect(store.queue, isEmpty);
      expect(store.currentTrack, isNull);
      expect(store.currentIndex, isNull);
      expect(store.position, Duration.zero);
      expect(store.duration, Duration.zero);
      expect(store.hasError, isFalse);
      expect(store.isLoading, isFalse);
      expect(engine.plays, 0);
      expect(engine.stops, 1);
    },
  );

  test(
    'dispose releases engine and ignores a pending load completion',
    () async {
      final loading = Completer<void>();
      engine.pendingLoad = loading;
      final start = store.playQueue([track('1')], startIndex: 0);
      store.dispose();
      loading.complete();
      await start;
      expect(engine.disposed, isTrue);
      expect(engine.plays, 0);
      store = PlaybackStore(FakePlaybackEngine());
    },
  );
}

class FakePlaybackEngine implements PlaybackEngine {
  final controller = StreamController<PlaybackEvent>.broadcast(sync: true);
  final loads = <Track>[];
  final seeks = <Duration>[];
  List<Track>? queue;
  int? startIndex;
  int requestId = 0;
  int plays = 0;
  int pauses = 0;
  int stops = 0;
  bool disposed = false;
  Object? loadFailure;
  Object? controlFailure;
  Completer<void>? pendingLoad;

  void emit({
    int? requestId,
    int? queueIndex,
    bool audioSessionChanged = false,
    PlaybackPhase phase = PlaybackPhase.ready,
    bool playing = true,
    Duration position = Duration.zero,
    Duration? duration,
  }) {
    controller.add(
      PlaybackEvent(
        requestId: requestId ?? this.requestId,
        queueIndex: queueIndex,
        audioSessionChanged: audioSessionChanged,
        phase: phase,
        playing: playing,
        position: position,
        duration: duration,
      ),
    );
  }

  @override
  Stream<PlaybackEvent> get events => controller.stream;
  @override
  Future<void> load(
    Track track, {
    required int requestId,
    List<Track>? queue,
    int? startIndex,
  }) async {
    this.queue = queue;
    this.startIndex = startIndex;
    loads.add(track);
    this.requestId = requestId;
    if (loadFailure case final failure?) throw failure;
    await pendingLoad?.future;
  }

  final presets = <EqualizerPreset>[];
  bool equalizerSupported = true;
  Completer<bool>? pendingPreset;

  @override
  Future<bool> setEqualizerPreset(EqualizerPreset preset) async {
    presets.add(preset);
    return await pendingPreset?.future ?? equalizerSupported;
  }

  @override
  Future<void> play() async {
    plays++;
  }

  @override
  Future<void> pause() async {
    pauses++;
  }

  @override
  Future<void> seek(Duration position) async {
    if (controlFailure case final failure?) throw failure;
    seeks.add(position);
  }

  @override
  Future<void> stop() async {
    stops++;
  }

  @override
  Future<void> dispose() async {
    disposed = true;
    await controller.close();
  }
}
