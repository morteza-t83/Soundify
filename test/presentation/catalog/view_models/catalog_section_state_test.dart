import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:soundify/core/models/page_result.dart';
import 'package:soundify/core/models/track.dart';
import 'package:soundify/presentation/catalog/view_models/catalog_section_state.dart';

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
  test('later page failure retains rows and retries the same page', () async {
    final requests = <int>[];
    var fail = true;
    final state = CatalogSectionState((page) async {
      requests.add(page);
      if (page == 1) return PageResult(items: [track], nextPage: 2);
      if (fail) throw Exception('offline');
      return PageResult(items: [track], nextPage: null);
    });
    addTearDown(state.dispose);
    await state.loadMore();
    await state.loadMore();
    expect(state.tracks, [track]);
    expect(state.hasError, isTrue);
    fail = false;
    await state.loadMore();
    await state.loadMore();
    expect(requests, [1, 2, 2]);
    expect(state.tracks, [track, track]);
    expect(state.hasMore, isFalse);
    expect(state.hasError, isFalse);
  });
  test('initial failure can retry to an empty terminal page', () async {
    var fail = true;
    final state = CatalogSectionState((_) async {
      if (fail) throw Exception('offline');
      return PageResult(items: [], nextPage: null);
    });
    addTearDown(state.dispose);
    await state.loadMore();
    expect(state.hasError, isTrue);
    fail = false;
    await state.loadMore();
    expect(state.tracks, isEmpty);
    expect(state.hasMore, isFalse);
    expect(state.hasError, isFalse);
  });
  test(
    'concurrent loads are suppressed and disposed completions ignored',
    () async {
      final completion = Completer<PageResult<Track>>();
      var calls = 0;
      final state = CatalogSectionState((_) {
        calls++;
        return completion.future;
      });
      final pending = state.loadMore();
      await state.loadMore();
      expect(calls, 1);
      state.dispose();
      completion.complete(PageResult(items: [track], nextPage: null));
      await pending;
      expect(state.tracks, isEmpty);
    },
  );
}
