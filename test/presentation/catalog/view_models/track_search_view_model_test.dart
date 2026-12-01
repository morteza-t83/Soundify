import 'package:soundify/application/library/stores/favorites_store.dart';

import '../../../application/library/stores/favorites_store_test.dart'
    show FakeFavoritesRepository;

import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:soundify/application/catalog/services/catalog_service.dart';
import 'package:soundify/core/models/page_result.dart';
import 'package:soundify/core/models/track.dart';
import 'package:soundify/data/catalog/repositories/catalog_repository.dart';
import 'package:soundify/presentation/catalog/view_models/track_search_view_model.dart';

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
  test('obsolete query cannot seed shared favorite state', () {
    fakeAsync((clock) {
      final repository = _CatalogRepository();
      final favorites = FavoritesStore(FakeFavoritesRepository());
      final model = TrackSearchViewModel(
        CatalogService(repository, favorites: favorites),
      );
      favorites.seed([track], requestRevision: favorites.revision);
      model.updateQuery('old');
      clock.elapse(const Duration(milliseconds: 300));
      model.updateQuery('new');
      repository.requests.single.response.complete(
        PageResult(
          items: [
            Track(
              id: '1',
              title: 'Old',
              artist: '',
              album: '',
              coverUrl: '',
              duration: Duration.zero,
              streamUrl: '',
              isFavorite: true,
            ),
          ],
          nextPage: null,
        ),
      );
      clock.flushMicrotasks();
      expect(favorites.isLiked('1'), isFalse);
      model.dispose();
      favorites.dispose();
    });
  });

  test(
    'picker and Search instances keep independent queries and pagination',
    () {
      fakeAsync((clock) {
        final repository = _CatalogRepository();
        final service = CatalogService(repository);
        final search = TrackSearchViewModel(service);
        final picker = TrackSearchViewModel(service);
        search.updateQuery('search tab');
        picker.updateQuery('picker');
        clock.elapse(const Duration(milliseconds: 300));
        repository.requests[0].response.complete(
          PageResult(items: [track], nextPage: 2),
        );
        repository.requests[1].response.complete(
          PageResult(items: [], nextPage: null),
        );
        clock.flushMicrotasks();
        expect(search.tracks, [track]);
        expect(search.hasMore, isTrue);
        expect(picker.tracks, isEmpty);
        expect(picker.hasMore, isFalse);
        picker.updateQuery('changed picker');
        picker.dispose();
        search.loadMore();
        expect(repository.requests.last.query, 'search tab');
        expect(repository.requests.last.page, 2);
        repository.requests.last.response.complete(
          PageResult(items: [], nextPage: null),
        );
        clock.flushMicrotasks();
        expect(search.tracks, [track]);
        search.dispose();
      });
    },
  );
  test('a single-character trimmed query searches after 300 ms', () {
    fakeAsync((clock) {
      final repository = _CatalogRepository();
      final model = TrackSearchViewModel(CatalogService(repository));
      model.updateQuery('  a  ');
      expect(model.canSearch, isTrue);
      clock.elapse(const Duration(milliseconds: 299));
      expect(repository.requests, isEmpty);
      clock.elapse(const Duration(milliseconds: 1));
      expect(repository.requests.single.query, 'a');
      repository.requests.single.response.complete(
        PageResult(items: [track], nextPage: null),
      );
      clock.flushMicrotasks();
      expect(model.tracks, [track]);
      expect(model.isLoading, isFalse);
      model.dispose();
    });
  });

  test('old query response cannot replace newer query results', () {
    fakeAsync((clock) {
      final repository = _CatalogRepository();
      final model = TrackSearchViewModel(CatalogService(repository));
      model.updateQuery('older');
      clock.elapse(const Duration(milliseconds: 300));
      model.updateQuery('newer');
      clock.elapse(const Duration(milliseconds: 300));
      repository.requests[1].response.complete(
        PageResult(items: [track], nextPage: null),
      );
      clock.flushMicrotasks();
      repository.requests[0].response.complete(
        PageResult(items: [], nextPage: 2),
      );
      clock.flushMicrotasks();
      expect(model.tracks, [track]);
      expect(model.hasMore, isFalse);
      expect(model.isLoading, isFalse);
      expect(model.hasError, isFalse);
      model.dispose();
    });
  });
  test('ignores empty input, trims queries, and debounces the last edit', () {
    fakeAsync((clock) {
      final repository = _CatalogRepository();
      final model = TrackSearchViewModel(CatalogService(repository));
      model.updateQuery('');
      clock.elapse(const Duration(seconds: 1));
      expect(repository.requests, isEmpty);
      model.updateQuery('  \t  ');
      clock.elapse(const Duration(seconds: 1));
      expect(repository.requests, isEmpty);
      expect(model.canSearch, isFalse);
      expect(model.hasMore, isFalse);
      expect(model.isLoading, isFalse);
      model.updateQuery('  a  ');
      clock.elapse(const Duration(milliseconds: 299));
      expect(repository.requests, isEmpty);
      model.updateQuery('  ab  ');
      clock.elapse(const Duration(milliseconds: 299));
      expect(repository.requests, isEmpty);
      clock.elapse(const Duration(milliseconds: 1));
      expect(repository.requests.single.query, 'ab');
      expect(repository.requests.single.page, 1);
      expect(model.isLoading, isTrue);
      repository.requests.single.response.complete(
        PageResult(items: [track], nextPage: null),
      );
      clock.flushMicrotasks();
      expect(model.tracks, [track]);
      expect(model.isLoading, isFalse);
      model.dispose();
    });
  });

  test(
    'old page is ignored during debounce and empty input clears results',
    () {
      fakeAsync((clock) {
        final repository = _CatalogRepository();
        final model = TrackSearchViewModel(CatalogService(repository));
        model.updateQuery('older');
        clock.elapse(const Duration(milliseconds: 300));
        repository.requests.single.response.complete(
          PageResult(items: [track], nextPage: 2),
        );
        clock.flushMicrotasks();
        model.loadMore();
        model.loadMore();
        expect(repository.requests.length, 2);
        model.updateQuery('newer');
        repository.requests[1].response.complete(
          PageResult(items: [track], nextPage: 3),
        );
        clock.flushMicrotasks();
        expect(model.tracks, isEmpty);
        expect(model.isLoading, isTrue);
        model.loadMore();
        expect(repository.requests.length, 2);
        clock.elapse(const Duration(milliseconds: 300));
        expect(repository.requests.last.query, 'newer');
        expect(repository.requests.last.page, 1);
        model.updateQuery(' \t ');
        repository.requests.last.response.complete(
          PageResult(items: [track], nextPage: 2),
        );
        clock.flushMicrotasks();
        clock.elapse(const Duration(seconds: 1));
        expect(model.tracks, isEmpty);
        expect(model.canSearch, isFalse);
        expect(model.isLoading, isFalse);
        expect(model.hasMore, isFalse);
        expect(repository.requests.length, 3);
        model.dispose();
      });
    },
  );

  test('old failure cannot change the current query loading state', () {
    fakeAsync((clock) {
      final repository = _CatalogRepository();
      final model = TrackSearchViewModel(CatalogService(repository));
      model.updateQuery('older');
      clock.elapse(const Duration(milliseconds: 300));
      model.updateQuery('newer');
      clock.elapse(const Duration(milliseconds: 300));
      repository.requests.first.response.completeError(Exception('offline'));
      clock.flushMicrotasks();
      expect(model.isLoading, isTrue);
      expect(model.hasError, isFalse);
      repository.requests.last.response.complete(
        PageResult(items: [], nextPage: null),
      );
      clock.flushMicrotasks();
      expect(model.tracks, isEmpty);
      expect(model.isLoading, isFalse);
      expect(model.hasMore, isFalse);
      model.dispose();
    });
  });

  test(
    'later page failure retains rows and retries the same query and page',
    () {
      fakeAsync((clock) {
        final repository = _CatalogRepository();
        final model = TrackSearchViewModel(CatalogService(repository));
        model.updateQuery('album');
        clock.elapse(const Duration(milliseconds: 300));
        repository.requests.single.response.complete(
          PageResult(items: [track], nextPage: 2),
        );
        clock.flushMicrotasks();
        model.loadMore();
        repository.requests.last.response.completeError(Exception('offline'));
        clock.flushMicrotasks();
        expect(model.tracks, [track]);
        expect(model.hasError, isTrue);
        expect(model.isLoading, isFalse);
        model.loadMore();
        expect(repository.requests.last.query, 'album');
        expect(repository.requests.map((request) => request.page), [1, 2, 2]);
        expect(model.hasError, isFalse);
        repository.requests.last.response.complete(
          PageResult(items: [track], nextPage: null),
        );
        clock.flushMicrotasks();
        expect(model.tracks, [track, track]);
        expect(model.hasMore, isFalse);
        model.loadMore();
        expect(repository.requests.length, 3);
        model.dispose();
      });
    },
  );

  test('initial failure can retry to an empty result', () {
    fakeAsync((clock) {
      final repository = _CatalogRepository();
      final model = TrackSearchViewModel(CatalogService(repository));
      model.updateQuery('album');
      clock.elapse(const Duration(milliseconds: 300));
      repository.requests.single.response.completeError(Exception('offline'));
      clock.flushMicrotasks();
      expect(model.hasError, isTrue);
      expect(model.tracks, isEmpty);
      model.loadMore();
      expect(repository.requests.last.query, 'album');
      expect(repository.requests.last.page, 1);
      repository.requests.last.response.complete(
        PageResult(items: [], nextPage: null),
      );
      clock.flushMicrotasks();
      expect(model.hasError, isFalse);
      expect(model.isLoading, isFalse);
      expect(model.tracks, isEmpty);
      expect(model.hasMore, isFalse);
      model.dispose();
    });
  });

  test('disposal cancels debounce and ignores pending completions', () {
    fakeAsync((clock) {
      final repository = _CatalogRepository();
      final service = CatalogService(repository);
      final debouncing = TrackSearchViewModel(service);
      debouncing.updateQuery('album');
      debouncing.dispose();
      clock.elapse(const Duration(seconds: 1));
      expect(repository.requests, isEmpty);
      final pending = TrackSearchViewModel(service);
      pending.updateQuery('album');
      clock.elapse(const Duration(milliseconds: 300));
      pending.dispose();
      repository.requests.single.response.complete(
        PageResult(items: [track], nextPage: null),
      );
      clock.flushMicrotasks();
      expect(pending.tracks, isEmpty);
    });
  });
}

class _Request {
  _Request(this.query, this.page);
  final String? query;
  final int page;
  final response = Completer<PageResult<Track>>();
}

class _CatalogRepository implements CatalogRepository {
  @override
  Future<Track> getTrack(String id) => throw UnimplementedError();

  final requests = <_Request>[];

  @override
  Future<PageResult<Track>> listTracks({
    int page = 1,
    String? query,
    String? artist,
  }) {
    final request = _Request(query, page);
    requests.add(request);
    return request.response.future;
  }

  @override
  Future<PageResult<Track>> listFeaturedTracks({int page = 1}) =>
      throw UnimplementedError();
}
