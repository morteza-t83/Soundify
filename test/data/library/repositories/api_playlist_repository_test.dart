import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:soundify/core/network/dio_client.dart';
import 'package:soundify/core/errors/request_failure.dart';
import 'package:soundify/data/library/repositories/api_playlist_repository.dart';

void main() {
  late Adapter adapter;
  late DioClient client;
  late ApiPlaylistRepository repository;
  setUp(() {
    adapter = Adapter();
    client = DioClient(
      baseUrl: 'https://example.test/api/v1',
      readAccessToken: () => 'access',
      adapter: adapter,
    );
    repository = ApiPlaylistRepository(client);
  });
  tearDown(() => client.close());
  test('list maps pagination and sends authenticated page request', () async {
    adapter.body = {
      'results': [metadata],
      'next': 'https://example.test/api/v1/playlists?page=2',
    };
    final page = await repository.listPlaylists();
    expect(page.nextPage, 2);
    expect(page.items.single.name, 'Study');
    expect(adapter.request.uri.path, '/api/v1/playlists');
    expect(adapter.request.uri.queryParameters, {'page': '1'});
    expect(adapter.request.headers['authorization'], 'Bearer access');
  });
  test(
    'detail preserves server track order without sorting positions',
    () async {
      adapter.body = {
        ...metadata,
        'tracks': [track('second', 9), track('first', 0)],
      };
      final detail = await repository.getPlaylist(1);
      expect(detail.tracks.map((t) => t.id), ['second', 'first']);
      expect(adapter.request.uri.path, '/api/v1/playlists/1');
    },
  );
  test(
    'create is private, update only sends metadata, delete accepts 204',
    () async {
      adapter.body = metadata;
      await repository.createPlaylist(name: 'Study', description: 'Music');
      expect(adapter.request.method, 'POST');
      expect(adapter.request.data, {
        'name': 'Study',
        'description': 'Music',
        'is_public': false,
      });
      await repository.updatePlaylist(1, name: 'New', description: '');
      expect(adapter.request.method, 'PATCH');
      expect(adapter.request.data, {'name': 'New', 'description': ''});
      adapter.status = 204;
      adapter.body = null;
      await repository.deletePlaylist(1);
      expect(adapter.request.method, 'DELETE');
    },
  );
  test(
    'track mutations use authenticated playlist paths and accept 204',
    () async {
      adapter.status = 201;
      adapter.body = {'playlist_id': 7, 'track_id': 'track-1', 'position': 2};
      await repository.addTrack(7, 'track-1');
      expect(adapter.request.method, 'POST');
      expect(adapter.request.uri.path, '/api/v1/playlists/7/tracks');
      expect(adapter.request.data, {'track_id': 'track-1'});
      expect(adapter.request.headers['authorization'], 'Bearer access');
      adapter.status = 204;
      adapter.body = null;
      await repository.removeTrack(7, 'track-1');
      expect(adapter.request.method, 'DELETE');
      expect(adapter.request.uri.path, '/api/v1/playlists/7/tracks/track-1');
      expect(adapter.request.headers['authorization'], 'Bearer access');
    },
  );
  test('duplicate addition preserves server failure code', () async {
    adapter.status = 409;
    adapter.body = {
      'error': {'code': 'already_in_playlist', 'message': 'Duplicate'},
    };
    await expectLater(
      repository.addTrack(1, 'track-1'),
      throwsA(
        isA<RequestFailure>().having(
          (f) => f.code,
          'code',
          'already_in_playlist',
        ),
      ),
    );
  });
  test('malformed playlist and pagination produce typed failures', () async {
    adapter.body = {
      'results': [metadata],
      'next': 'invalid',
    };
    await expectLater(
      repository.listPlaylists(),
      throwsA(isA<RequestFailure>()),
    );
    adapter.body = {...metadata, 'tracks': 'invalid'};
    await expectLater(
      repository.getPlaylist(1),
      throwsA(isA<RequestFailure>()),
    );
  });
}

final metadata = {
  'id': 1,
  'name': 'Study',
  'description': 'Music',
  'track_count': 2,
};
Map<String, dynamic> track(String id, int position) => {
  'id': id,
  'title': id,
  'artist': 'Artist',
  'album': 'Album',
  'duration': 60,
  'cover_url': '',
  'stream_url': '',
  'position': position,
};

class Adapter implements HttpClientAdapter {
  Object? body;
  int status = 200;
  late RequestOptions request;
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    request = options;
    return ResponseBody.fromString(
      status == 204 ? '' : jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}
