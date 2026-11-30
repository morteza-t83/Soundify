import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:soundify/core/errors/request_failure.dart';
import 'package:soundify/core/network/dio_client.dart';
import 'package:soundify/data/catalog/repositories/api_catalog_repository.dart';

void main() {
  late _Adapter adapter;
  late DioClient client;
  late ApiCatalogRepository repository;
  setUp(() {
    adapter = _Adapter();
    client = DioClient(
      baseUrl: 'https://example.test/api/v1',
      readAccessToken: () => 'access',
      adapter: adapter,
    );
    repository = ApiCatalogRepository(client);
  });
  tearDown(() => client.close());
  test(
    'catalog sends bearer auth and optional filters and maps metadata',
    () async {
      final page = await repository.listTracks(
        page: 2,
        query: 'Title',
        artist: 'Artist',
      );
      expect(adapter.request.uri.path, '/api/v1/tracks');
      expect(adapter.request.uri.queryParameters, {
        'page': '2',
        'q': 'Title',
        'artist': 'Artist',
      });
      expect(adapter.request.headers['authorization'], 'Bearer access');
      expect(page.nextPage, 3);
      final track = page.items.single;
      expect(track.title, 'Title');
      expect(track.artist, 'Artist');
      expect(track.album, 'Album');
      expect(track.duration, const Duration(seconds: 65));
      expect(track.coverUrl, 'https://example.test/cover');
      expect(track.streamUrl, 'https://example.test/stream');
      expect(track.isFavorite, isTrue);
    },
  );
  test('featured uses its endpoint and null next ends pagination', () async {
    adapter.body['next'] = null;
    (adapter.body['results'] as List).single.remove('is_favorite');
    final page = await repository.listFeaturedTracks();
    expect(adapter.request.uri.path, '/api/v1/tracks/featured');
    expect(adapter.request.headers['authorization'], 'Bearer access');
    expect(page.nextPage, isNull);
    expect(page.items.single.isFavorite, isFalse);
  });
  test('malformed track and pagination become typed failures', () async {
    adapter.body['next'] = 'bad';
    await expectLater(repository.listTracks(), throwsA(isA<RequestFailure>()));
    adapter.body['next'] = null;
    (adapter.body['results'] as List).single['duration'] = 'invalid';
    await expectLater(repository.listTracks(), throwsA(isA<RequestFailure>()));
  });
}

class _Adapter implements HttpClientAdapter {
  late RequestOptions request;
  final Map<String, dynamic> body = {
    'next': 'https://example.test/api/v1/tracks?page=3',
    'results': [
      {
        'id': '1',
        'title': 'Title',
        'artist': 'Artist',
        'album': 'Album',
        'duration': 65,
        'cover_url': 'https://example.test/cover',
        'stream_url': 'https://example.test/stream',
        'is_favorite': true,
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
    return ResponseBody.fromString(
      jsonEncode(body),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}
