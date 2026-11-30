import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:soundify/core/errors/request_failure.dart';
import 'package:soundify/core/network/dio_client.dart';
import 'package:soundify/data/library/repositories/api_favorites_repository.dart';

void main() {
  late _Adapter adapter;
  late DioClient client;
  late ApiFavoritesRepository repository;
  setUp(() {
    adapter = _Adapter();
    client = DioClient(
      baseUrl: 'https://example.test/api/v1',
      readAccessToken: () => 'access',
      adapter: adapter,
    );
    repository = ApiFavoritesRepository(client);
  });
  tearDown(() => client.close());
  test(
    'favorites sends bearer auth and maps rows without is_favorite as liked',
    () async {
      final tracks = await repository.listFavorites();
      expect(adapter.request.uri.path, '/api/v1/favorites');
      expect(adapter.request.uri.queryParameters, {'page': '1'});
      expect(adapter.request.headers['authorization'], 'Bearer access');
      expect(tracks.items.single.id, '1');
      expect(tracks.items.single.isFavorite, isTrue);
      expect(tracks.items.single.duration, const Duration(seconds: 65));
    },
  );
  test(
    'like posts a track ID and unlike deletes the encoded track path',
    () async {
      adapter.status = 201;
      await repository.setLiked('track/id', true);
      expect(adapter.request.method, 'POST');
      expect(adapter.request.data, {'track_id': 'track/id'});
      expect(adapter.request.headers['authorization'], 'Bearer access');
      adapter.status = 204;
      await repository.setLiked('track/id', false);
      expect(adapter.request.method, 'DELETE');
      expect(
        adapter.request.uri.toString(),
        'https://example.test/api/v1/favorites/track%2Fid',
      );
      expect(adapter.request.headers['authorization'], 'Bearer access');
    },
  );
  test('favorites returns one page without fetching the next page', () async {
    adapter.bodies.add({
      'next': 'https://example.test/api/v1/favorites?page=2',
      'results': [adapter.body['results'].single],
    });
    adapter.bodies.add({
      'next': null,
      'results': [
        {...adapter.body['results'].single as Map<String, dynamic>, 'id': '2'},
      ],
    });
    final tracks = await repository.listFavorites();
    expect(adapter.requests, hasLength(1));
    expect(tracks.nextPage, 2);
    expect(tracks.items.map((track) => track.id), ['1']);
    expect(
      adapter.requests.map((request) => request.uri.queryParameters['page']),
      ['1'],
    );
    expect(
      adapter.requests.every(
        (request) => request.headers['authorization'] == 'Bearer access',
      ),
      isTrue,
    );
  });
  test('requested page is sent and null next ends pagination', () async {
    final page = await repository.listFavorites(page: 2);
    expect(adapter.request.uri.queryParameters, {'page': '2'});
    expect(page.nextPage, isNull);
  });
  test(
    'invalid pagination fails instead of looping or returning a partial list',
    () async {
      adapter.body['next'] = 'https://example.test/api/v1/favorites?page=1';
      await expectLater(
        repository.listFavorites(),
        throwsA(isA<RequestFailure>()),
      );
    },
  );
  test('malformed favorite lists and rows become typed failures', () async {
    adapter.body['results'] = 'invalid';
    await expectLater(
      repository.listFavorites(),
      throwsA(isA<RequestFailure>()),
    );
    adapter.body['results'] = [
      {'id': '1', 'duration': 'invalid'},
    ];
    await expectLater(
      repository.listFavorites(),
      throwsA(isA<RequestFailure>()),
    );
  });
}

class _Adapter implements HttpClientAdapter {
  late RequestOptions request;
  int status = 200;
  final bodies = <Map<String, dynamic>>[];
  final requests = <RequestOptions>[];
  final Map<String, dynamic> body = {
    'results': [
      {
        'id': '1',
        'title': 'Title',
        'artist': 'Artist',
        'album': 'Album',
        'duration': 65,
        'cover_url': '',
        'stream_url': '',
      },
    ],
  };
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    request = options;
    requests.add(options);
    final responseBody = bodies.isEmpty ? body : bodies.removeAt(0);
    return ResponseBody.fromString(
      status == 204 ? '' : jsonEncode(responseBody),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}
