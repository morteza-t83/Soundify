import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:soundify/core/errors/request_failure.dart';
import 'package:soundify/application/library/stores/favorites_store.dart';
import 'package:soundify/core/models/track.dart';
import 'package:soundify/core/models/page_result.dart';
import 'package:soundify/data/library/repositories/favorites_repository.dart';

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

const likedTrack = Track(
  id: '1',
  title: 'Title',
  artist: 'Artist',
  album: 'Album',
  coverUrl: '',
  duration: Duration(seconds: 65),
  streamUrl: '',
  isFavorite: true,
);

void main() {
  test(
    'failed optimistic like restores shared state and releases pending change',
    () async {
      final repository = FakeFavoritesRepository();
      final store = FavoritesStore(repository);
      addTearDown(store.dispose);
      store.seed([track], requestRevision: store.revision);
      final observed = <bool>[];
      store.addListener(() => observed.add(store.isLiked('1')));
      final change = store.setLiked('1', true);
      expect(store.isLiked('1'), isTrue);
      expect(store.isPending('1'), isTrue);
      final failure = expectLater(change, throwsStateError);
      repository.change.completeError(StateError('offline'));
      await failure;
      expect(store.isLiked('1'), isFalse);
      expect(store.isPending('1'), isFalse);
      expect(store.tracks, isEmpty);
      expect(observed, [true, false]);
    },
  );
  test(
    'one change per track is pending and already favorited confirms a like',
    () async {
      final repository = FakeFavoritesRepository();
      final store = FavoritesStore(repository);
      addTearDown(store.dispose);
      store.seed([track], requestRevision: store.revision);
      final change = store.setLiked('1', true);
      await store.setLiked('1', false);
      expect(repository.changes, 1);
      repository.change.completeError(
        const RequestFailure(
          kind: RequestFailureKind.response,
          statusCode: 409,
          code: 'already_favorited',
        ),
      );
      await change;
      expect(store.isLiked('1'), isTrue);
      expect(store.tracks.single.id, '1');
      expect(store.isPending('1'), isFalse);
    },
  );

  test(
    'other conflicts roll back and failed unlike restores the favorite row',
    () async {
      final repository = FakeFavoritesRepository();
      final store = FavoritesStore(repository);
      addTearDown(store.dispose);
      store.seed([track], requestRevision: store.revision);
      final like = store.setLiked('1', true);
      final failedLike = expectLater(like, throwsA(isA<RequestFailure>()));
      repository.change.completeError(
        const RequestFailure(
          kind: RequestFailureKind.response,
          statusCode: 409,
          code: 'other_conflict',
        ),
      );
      await failedLike;
      expect(store.isLiked('1'), isFalse);
      repository.change = Completer<void>();
      final retry = store.setLiked('1', true);
      repository.change.complete();
      await retry;
      repository.change = Completer<void>();
      final unlike = store.setLiked('1', false);
      expect(store.tracks, isEmpty);
      final failedUnlike = expectLater(unlike, throwsStateError);
      repository.change.completeError(StateError('offline'));
      await failedUnlike;
      expect(store.tracks.single.id, '1');
      expect(store.isLiked('1'), isTrue);
    },
  );

  test(
    'late catalog and favorites responses preserve newer local changes',
    () async {
      final repository = FakeFavoritesRepository();
      final store = FavoritesStore(repository);
      addTearDown(store.dispose);
      final oldRevision = store.revision;
      store.seed([track], requestRevision: oldRevision);
      final load = store.loadMore();
      final change = store.setLiked('1', true);
      repository.change.complete();
      await change;
      store.seed([track], requestRevision: oldRevision);
      expect(store.isLiked('1'), isTrue);
      final unlikeRepository = repository.change = Completer<void>();
      final unlike = store.setLiked('1', false);
      unlikeRepository.complete();
      await unlike;
      repository.responses.single.complete(
        PageResult(items: [likedTrack], nextPage: null),
      );
      await load;
      expect(store.isLiked('1'), isFalse);
      expect(store.tracks, isEmpty);
    },
  );

  test(
    'failed initial load retains local likes and retries the first page',
    () async {
      final repository = FakeFavoritesRepository();
      final store = FavoritesStore(repository);
      addTearDown(store.dispose);
      store.seed([track], requestRevision: store.revision);
      final change = store.setLiked('1', true);
      repository.change.complete();
      await change;
      final first = store.loadMore();
      expect(store.isLoading, isTrue);
      repository.responses[0].completeError(StateError('offline'));
      await first;
      expect(store.hasError, isTrue);
      expect(store.tracks.single.id, '1');
      final retry = store.loadMore();
      repository.responses[1].complete(
        PageResult(items: [likedTrack, favorite('2')], nextPage: null),
      );
      await retry;
      expect(store.hasError, isFalse);
      expect(store.hasLoaded, isTrue);
      expect(store.tracks.map((track) => track.id), ['1', '2']);
    },
  );

  test('empty and failed loads have distinct states', () async {
    final repository = FakeFavoritesRepository();
    final store = FavoritesStore(repository);
    addTearDown(store.dispose);
    final load = store.loadMore();
    repository.responses[0].completeError(StateError('offline'));
    await load;
    expect(store.hasError, isTrue);
    expect(store.hasLoaded, isFalse);
    final retry = store.loadMore();
    repository.responses[1].complete(PageResult(items: [], nextPage: null));
    await retry;
    expect(store.hasLoaded, isTrue);
    expect(store.hasError, isFalse);
    expect(store.tracks, isEmpty);
  });

  test(
    'session end clears state and ignores old list and mutation completions',
    () async {
      final repository = FakeFavoritesRepository();
      final store = FavoritesStore(repository);
      addTearDown(store.dispose);
      final oldRevision = store.revision;
      store.seed([track], requestRevision: oldRevision);
      final change = store.setLiked('1', true);
      final load = store.loadMore();
      store.clear();
      store.seed([likedTrack], requestRevision: oldRevision);
      repository.change.completeError(StateError('old session'));
      repository.responses[0].complete(
        PageResult(items: [likedTrack], nextPage: null),
      );
      await Future.wait([change, load]);
      expect(store.isLiked('1'), isFalse);
      expect(store.isPending('1'), isFalse);
      expect(store.tracks, isEmpty);
      expect(store.hasLoaded, isFalse);
      expect(store.isLoading, isFalse);
    },
  );
  test(
    'confirmed unlike after the final page does not offer more tracks',
    () async {
      final repository = FakeFavoritesRepository();
      final store = FavoritesStore(repository);
      addTearDown(store.dispose);
      final first = store.loadMore();
      await store.loadMore();
      expect(repository.responses, hasLength(1));
      repository.responses[0].complete(
        PageResult(
          items: [likedTrack, favorite('2'), favorite('3')],
          nextPage: null,
        ),
      );
      await first;
      final unlike = store.setLiked('1', false);
      repository.change.complete();
      await unlike;
      expect(store.tracks.map((track) => track.id), ['2', '3']);
      expect(store.hasLoaded, isTrue);
      expect(store.hasMore, isFalse);
      repository.change = Completer<void>();
      final likeAgain = store.setLiked('1', true);
      repository.change.complete();
      await likeAgain;
      expect(store.hasMore, isFalse);
      await store.loadMore();
      expect(repository.responses, hasLength(1));
    },
  );

  test(
    'load more appends tracks once and hides after the final page',
    () async {
      final repository = FakeFavoritesRepository();
      final store = FavoritesStore(repository);
      addTearDown(store.dispose);
      expect(store.hasMore, isFalse);
      final first = store.loadMore();
      repository.responses[0].complete(
        PageResult(items: [likedTrack], nextPage: 2),
      );
      await first;
      expect(store.tracks.map((track) => track.id), ['1']);
      expect(store.hasMore, isTrue);
      expect(repository.pages, [1]);
      final more = store.loadMore();
      await store.loadMore();
      expect(repository.pages, [1, 2]);
      repository.responses[1].complete(
        PageResult(items: [likedTrack, favorite('2')], nextPage: null),
      );
      await more;
      expect(store.tracks.map((track) => track.id), ['1', '2']);
      expect(store.hasMore, isFalse);
      await store.loadMore();
      expect(repository.pages, [1, 2]);
    },
  );

  test(
    'later page failure retains tracks and retries the failed page',
    () async {
      final repository = FakeFavoritesRepository();
      final store = FavoritesStore(repository);
      addTearDown(store.dispose);
      final first = store.loadMore();
      repository.responses[0].complete(
        PageResult(items: [likedTrack], nextPage: 2),
      );
      await first;
      final more = store.loadMore();
      repository.responses[1].completeError(StateError('offline'));
      await more;
      expect(store.tracks.single.id, '1');
      expect(store.hasError, isTrue);
      expect(store.hasMore, isTrue);
      final retry = store.loadMore();
      expect(repository.pages, [1, 2, 2]);
      repository.responses[2].complete(
        PageResult(items: [favorite('2')], nextPage: null),
      );
      await retry;
      expect(store.tracks.map((track) => track.id), ['1', '2']);
      expect(store.hasError, isFalse);
      expect(store.hasMore, isFalse);
    },
  );

  test('unliking reconciles the boundary one page per action without skipping tracks', () async {
    final repository = FakeFavoritesRepository();
    final store = FavoritesStore(repository);
    addTearDown(store.dispose);
    final first = store.loadMore();
    repository.responses[0].complete(
      PageResult(items: [likedTrack, favorite('2')], nextPage: 2),
    );
    await first;
    final unlike = store.setLiked('1', false);
    repository.change.complete();
    await unlike;
    expect(store.hasMore, isTrue);
    expect(repository.pages, [1]);
    final more = store.loadMore();
    repository.responses[1].complete(
      PageResult(items: [favorite('2'), favorite('3')], nextPage: 2),
    );
    await Future<void>.value();
    await more;
    expect(repository.pages, [1, 1]);
    expect(store.tracks.map((track) => track.id), ['2', '3']);
    final next = store.loadMore();
    expect(repository.pages, [1, 1, 2]);
    repository.responses[2].complete(
      PageResult(items: [favorite('4')], nextPage: null),
    );
    await next;
    expect(store.tracks.map((track) => track.id), ['2', '3', '4']);
    expect(store.hasMore, isFalse);
  });

  test(
    'disposed session ignores late catalog and mutation responses',
    () async {
      final repository = FakeFavoritesRepository();
      final store = FavoritesStore(repository);
      store.seed([track], requestRevision: store.revision);
      final change = store.setLiked('1', true);
      store.clear();
      store.dispose();
      repository.change.completeError(StateError('old session'));
      await change;
      store.seed([likedTrack], requestRevision: 0);
      expect(store.tracks, isEmpty);
    },
  );
}

class FakeFavoritesRepository implements FavoritesRepository {
  Completer<void> change = Completer<void>();
  int changes = 0;
  final pages = <int>[];
  final responses = <Completer<PageResult<Track>>>[];
  @override
  Future<void> setLiked(String trackId, bool liked) {
    changes++;
    return change.future;
  }

  @override
  Future<PageResult<Track>> listFavorites({int page = 1}) {
    pages.add(page);
    final response = Completer<PageResult<Track>>();
    responses.add(response);
    return response.future;
  }
}

Track favorite(String id) => Track(
  id: id,
  title: 'Title',
  artist: 'Artist',
  album: 'Album',
  coverUrl: '',
  duration: Duration(seconds: 65),
  streamUrl: '',
  isFavorite: true,
);
