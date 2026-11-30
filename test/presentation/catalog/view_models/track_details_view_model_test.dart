import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:soundify/application/catalog/services/catalog_service.dart';
import 'package:soundify/application/library/stores/favorites_store.dart';
import 'package:soundify/core/models/page_result.dart';
import 'package:soundify/core/models/track.dart';
import 'package:soundify/data/catalog/repositories/catalog_repository.dart';
import 'package:soundify/data/library/repositories/favorites_repository.dart';
import 'package:soundify/presentation/catalog/view_models/track_details_view_model.dart';

const track = Track(
  id: '1',
  title: 'Title',
  artist: 'Artist',
  album: 'Album',
  coverUrl: '',
  duration: Duration(seconds: 65),
  streamUrl: '',
  isFavorite: false,
);

void main() {
  late _CatalogRepository repository;
  late FavoritesStore favorites;
  late TrackDetailsViewModel model;
  setUp(() {
    repository = _CatalogRepository();
    favorites = FavoritesStore(_FavoritesRepository());
    model = TrackDetailsViewModel(
      CatalogService(repository, favorites: favorites),
      '1',
    );
  });
  tearDown(() {
    model.dispose();
    favorites.dispose();
  });

  test('loads on demand once and seeds shared favorite state', () async {
    expect(repository.requests, isEmpty);
    expect(model.track, isNull);
    final pending = model.load();
    expect(model.isLoading, isTrue);
    await model.load();
    expect(repository.requests, ['1']);
    repository.response.complete(track);
    await pending;
    await model.load();
    expect(repository.requests, ['1']);
    expect(model.track, track);
    expect(model.isLoading, isFalse);
    expect(model.hasError, isFalse);
    await favorites.setLiked('1', true);
    expect(favorites.tracks.single, track);
  });

  test('failure exposes retry and retry loads the same track', () async {
    final pending = model.load();
    repository.response.completeError(StateError('offline'));
    await pending;
    expect(model.hasError, isTrue);
    expect(model.isLoading, isFalse);
    expect(model.track, isNull);
    repository.response = Completer<Track>();
    final retry = model.load();
    expect(model.hasError, isFalse);
    expect(model.isLoading, isTrue);
    repository.response.complete(track);
    await retry;
    expect(repository.requests, ['1', '1']);
    expect(model.track, track);
    expect(model.hasError, isFalse);
  });

  test('late detail response preserves a newer local like', () async {
    final pending = model.load();
    await favorites.setLiked('1', true);
    repository.response.complete(track);
    await pending;
    expect(favorites.isLiked('1'), isTrue);
  });

  test('late response cannot reseed favorites after session ends', () async {
    final pending = model.load();
    favorites.clear();
    repository.response.complete(track);
    await pending;
    await favorites.setLiked('1', true);
    expect(favorites.tracks, isEmpty);
  });

  test('disposed dialog ignores late completion', () async {
    final disposedModel = TrackDetailsViewModel(
      CatalogService(repository),
      '1',
    );
    final pending = disposedModel.load();
    disposedModel.dispose();
    repository.response.complete(track);
    await pending;
    expect(disposedModel.track, isNull);
  });
}

class _CatalogRepository implements CatalogRepository {
  final requests = <String>[];
  var response = Completer<Track>();

  @override
  Future<Track> getTrack(String id) {
    requests.add(id);
    return response.future;
  }

  @override
  Future<PageResult<Track>> listTracks({
    int page = 1,
    String? query,
    String? artist,
  }) => throw UnimplementedError();

  @override
  Future<PageResult<Track>> listFeaturedTracks({int page = 1}) =>
      throw UnimplementedError();
}

class _FavoritesRepository implements FavoritesRepository {
  @override
  Future<void> setLiked(String id, bool liked) async {}

  @override
  Future<PageResult<Track>> listFavorites({int page = 1}) =>
      throw UnimplementedError();
}
