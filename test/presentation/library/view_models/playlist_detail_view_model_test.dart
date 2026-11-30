import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:soundify/application/library/services/playlist_service.dart';
import 'package:soundify/core/errors/request_failure.dart';
import 'package:soundify/core/models/page_result.dart';
import 'package:soundify/core/models/playlist.dart';
import 'package:soundify/core/models/track.dart';
import 'package:soundify/data/library/repositories/playlist_repository.dart';
import 'package:soundify/presentation/library/view_models/playlist_detail_view_model.dart';

Track track(String id) => Track(
  id: id,
  title: id,
  artist: '',
  album: '',
  coverUrl: '',
  duration: Duration.zero,
  streamUrl: '',
  isFavorite: false,
);

void main() {
  late Repository repository;
  late PlaylistDetailViewModel model;
  setUp(() {
    repository = Repository();
    model = PlaylistDetailViewModel(PlaylistService(repository), 7);
  });
  tearDown(() => model.dispose());

  test('addition waits for confirmation then reloads server order', () async {
    await model.load();
    repository.mutation = Completer<void>();
    final pending = model.addTrack('new');
    expect(model.isMutating, isTrue);
    expect(model.detail!.tracks.map((t) => t.id), ['original']);
    await expectLater(model.addTrack('other'), throwsStateError);
    repository.tracks = [track('new'), track('original')];
    repository.mutation!.complete();
    expect(await pending, PlaylistTrackAddition.added);
    expect(repository.lastPlaylist, 7);
    expect(repository.lastTrack, 'new');
    expect(model.detail!.tracks.map((t) => t.id), ['new', 'original']);
    expect(model.isMutating, isFalse);
  });
  test(
    'duplicate reports ordinary outcome without duplicating a row',
    () async {
      await model.load();
      repository.failure = const RequestFailure(
        kind: RequestFailureKind.response,
        statusCode: 409,
        code: 'already_in_playlist',
      );
      expect(
        await model.addTrack('original'),
        PlaylistTrackAddition.alreadyInPlaylist,
      );
      expect(model.detail!.tracks.map((t) => t.id), ['original']);
      expect(model.isMutating, isFalse);
    },
  );
  test(
    'other addition failures propagate and retain the displayed list',
    () async {
      await model.load();
      final previous = model.detail;
      repository.failure = const RequestFailure(
        kind: RequestFailureKind.connection,
      );
      await expectLater(model.addTrack('new'), throwsA(isA<RequestFailure>()));
      expect(model.detail, same(previous));
      expect(model.isMutating, isFalse);
    },
  );
  test(
    'confirmed addition with failed refresh retains rows and permits retry',
    () async {
      await model.load();
      repository.failLoad = true;
      expect(await model.addTrack('new'), PlaylistTrackAddition.added);
      expect(model.detail!.tracks.single.id, 'original');
      expect(model.hasError, isTrue);
      repository.failLoad = false;
      repository.tracks = [track('original'), track('new')];
      await model.load();
      expect(model.detail!.tracks.length, 2);
      expect(model.hasError, isFalse);
    },
  );
  test(
    'removal waits for confirmation and preserves remaining order',
    () async {
      repository.tracks = [track('first'), track('original'), track('last')];
      await model.load();
      repository.mutation = Completer<void>();
      final pending = model.removeTrack('original');
      expect(model.detail!.tracks.length, 3);
      repository.mutation!.complete();
      await pending;
      expect(repository.lastPlaylist, 7);
      expect(repository.lastTrack, 'original');
      expect(model.detail!.tracks.map((t) => t.id), ['first', 'last']);
      expect(model.detail!.playlist.trackCount, 2);
      expect(model.isMutating, isFalse);
    },
  );
  test('failed removal retains rows and permits retry', () async {
    await model.load();
    repository.failure = StateError('offline');
    await expectLater(model.removeTrack('original'), throwsStateError);
    expect(model.detail!.tracks.single.id, 'original');
    expect(model.isMutating, isFalse);
    repository.failure = null;
    await model.removeTrack('original');
    expect(model.detail!.tracks, isEmpty);
  });
  test('disposal discards pending addition and removal completions', () async {
    for (final remove in [false, true]) {
      final disposed = PlaylistDetailViewModel(PlaylistService(repository), 7);
      await disposed.load();
      final previous = disposed.detail;
      repository.mutation = Completer<void>();
      final pending = remove
          ? disposed.removeTrack('original')
          : disposed.addTrack('new');
      disposed.dispose();
      repository.mutation!.complete();
      await pending;
      expect(disposed.detail, same(previous));
    }
  });
}

class Repository implements PlaylistRepository {
  List<Track> tracks = [track('original')];
  Completer<void>? mutation;
  Object? failure;
  bool failLoad = false;
  int? lastPlaylist;
  String? lastTrack;
  Future<void> mutate(int id, String trackId) async {
    lastPlaylist = id;
    lastTrack = trackId;
    if (failure != null) throw failure!;
    await mutation?.future;
  }

  @override
  Future<void> addTrack(int id, String trackId) => mutate(id, trackId);
  @override
  Future<void> removeTrack(int id, String trackId) => mutate(id, trackId);
  @override
  Future<PlaylistDetail> getPlaylist(int id) async {
    if (failLoad) throw StateError('offline');
    return PlaylistDetail(
      playlist: Playlist(
        id: id,
        name: 'Playlist',
        description: '',
        trackCount: tracks.length,
      ),
      tracks: tracks,
    );
  }

  @override
  Future<PageResult<Playlist>> listPlaylists({int page = 1}) =>
      throw UnimplementedError();
  @override
  Future<Playlist> createPlaylist({
    required String name,
    required String description,
  }) => throw UnimplementedError();
  @override
  Future<Playlist> updatePlaylist(
    int id, {
    required String name,
    required String description,
  }) => throw UnimplementedError();
  @override
  Future<void> deletePlaylist(int id) => throw UnimplementedError();
}
