import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:soundify/core/models/page_result.dart';
import 'package:soundify/core/models/playlist.dart';
import 'package:soundify/data/library/repositories/playlist_repository.dart';
import 'package:soundify/application/library/services/playlist_service.dart';
import 'package:soundify/presentation/library/view_models/playlists_view_model.dart';
import 'package:soundify/presentation/library/view_models/playlist_detail_view_model.dart';

const playlist = Playlist(id: 1, name: 'Study', description: '', trackCount: 0);
void main() {
  test(
    'deletion invalidates a pending page and reloads the boundary',
    () async {
      final repository = FakeRepository();
      final model = PlaylistsViewModel(PlaylistService(repository));
      addTearDown(model.dispose);
      await model.loadMore();
      repository.pending = Completer<PageResult<Playlist>>();
      final pending = model.loadMore();
      model.remove(playlist.id);
      repository.pending!.complete(
        PageResult(items: [playlist], nextPage: null),
      );
      await pending;
      expect(model.playlists, isEmpty);
      expect(model.hasMore, isTrue);
      repository.pending = null;
      await model.loadMore();
      expect(repository.pages, [1, 2, 1]);
      expect(model.playlists, [playlist]);
    },
  );

  test('later page failure retains rows and retries the same page', () async {
    final repository = FakeRepository();
    final model = PlaylistsViewModel(PlaylistService(repository));
    await model.loadMore();
    repository.fail = true;
    await model.loadMore();
    expect(model.playlists.single.id, 1);
    expect(model.hasError, isTrue);
    repository.fail = false;
    await model.loadMore();
    expect(repository.pages, [1, 2, 2]);
    expect(model.hasMore, isFalse);
    expect(model.playlists.length, 1);
    model.dispose();
  });
  test(
    'saved metadata replaces an existing row and removal clears it',
    () async {
      final model = PlaylistsViewModel(PlaylistService(FakeRepository()));
      await model.loadMore();
      model.applySaved(
        const Playlist(
          id: 1,
          name: 'New',
          description: 'Updated',
          trackCount: 0,
        ),
      );
      expect(model.playlists.single.name, 'New');
      model.remove(1);
      expect(model.playlists, isEmpty);
      model.dispose();
    },
  );
  test(
    'detail refresh failure preserves previous detail and supports retry',
    () async {
      final repository = FakeRepository();
      final model = PlaylistDetailViewModel(PlaylistService(repository), 1);
      await model.load();
      repository.fail = true;
      await model.load();
      expect(model.detail!.playlist.id, 1);
      expect(model.hasError, isTrue);
      repository.fail = false;
      await model.load();
      expect(model.hasError, isFalse);
      model.dispose();
    },
  );
  test('disposed list discards a late page', () async {
    final repository = FakeRepository()
      ..pending = Completer<PageResult<Playlist>>();
    final model = PlaylistsViewModel(PlaylistService(repository));
    final loading = model.loadMore();
    model.dispose();
    repository.pending!.complete(PageResult(items: [playlist], nextPage: null));
    await loading;
    expect(model.playlists, isEmpty);
  });
  test('service trims metadata and rejects empty names', () async {
    final repository = FakeRepository();
    final service = PlaylistService(repository);
    await service.savePlaylist(name: ' Study ', description: ' Music ');
    expect(repository.savedName, 'Study');
    expect(repository.savedDescription, 'Music');
    expect(
      () => service.savePlaylist(name: ' ', description: ''),
      throwsArgumentError,
    );
  });
}

class FakeRepository implements PlaylistRepository {
  bool fail = false;
  final pages = <int>[];
  Completer<PageResult<Playlist>>? pending;
  String? savedName;
  String? savedDescription;
  @override
  Future<PageResult<Playlist>> listPlaylists({int page = 1}) async {
    pages.add(page);
    if (pending != null) return pending!.future;
    if (fail) throw StateError('offline');
    return PageResult(items: [playlist], nextPage: page == 1 ? 2 : null);
  }

  @override
  Future<PlaylistDetail> getPlaylist(int id) async {
    if (fail) throw StateError('offline');
    return PlaylistDetail(playlist: playlist, tracks: []);
  }

  @override
  Future<Playlist> createPlaylist({
    required String name,
    required String description,
  }) async {
    savedName = name;
    savedDescription = description;
    return playlist;
  }

  @override
  Future<Playlist> updatePlaylist(
    int id, {
    required String name,
    required String description,
  }) => createPlaylist(name: name, description: description);
  @override
  Future<void> addTrack(int id, String trackId) async {}
  @override
  Future<void> removeTrack(int id, String trackId) async {}
  @override
  Future<void> deletePlaylist(int id) async {}
}
