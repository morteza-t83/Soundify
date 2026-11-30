import 'package:dio/dio.dart';

import '../../../core/models/page_result.dart';
import '../../../core/models/playlist.dart';
import '../../../core/errors/request_failure.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/network/auth_interceptor.dart';
import '../dtos/playlist_dto.dart';
import '../mappers/playlist_mapper.dart';
import 'playlist_repository.dart';

class ApiPlaylistRepository implements PlaylistRepository {
  ApiPlaylistRepository(this._client);
  final DioClient _client;
  Future<T> _request<T>(
    String path,
    T Function(Object?) decode, {
    String method = 'GET',
    Object? data,
    Map<String, dynamic>? query,
  }) async {
    final response = await _client.request<Object?>(
      path,
      data: data,
      queryParameters: query,
      options: Options(
        method: method,
        extra: {AuthInterceptor.requiresAuthKey: true},
      ),
    );
    try {
      return decode(response.data);
    } on FormatException {
      throw RequestFailure(
        kind: RequestFailureKind.unexpected,
        statusCode: response.statusCode,
      );
    }
  }

  @override
  Future<PageResult<Playlist>> listPlaylists({int page = 1}) =>
      _request('/playlists', (body) {
        if (body is! Map<String, dynamic> ||
            body['results'] is! List ||
            (body['next'] != null && body['next'] is! String)) {
          throw const FormatException('Invalid page');
        }
        int? next;
        if (body['next'] != null) {
          next = int.tryParse(
            Uri.parse(body['next'] as String).queryParameters['page'] ?? '',
          );
          if (next == null || next <= page) {
            throw const FormatException('Invalid next page');
          }
        }
        return PageResult(
          items: (body['results'] as List)
              .map((item) => mapPlaylist(PlaylistDto.fromJson(item)))
              .toList(),
          nextPage: next,
        );
      }, query: {'page': page});
  @override
  Future<PlaylistDetail> getPlaylist(int id) => _request(
    '/playlists/$id',
    (body) => mapPlaylistDetail(PlaylistDto.fromJson(body, detail: true)),
  );
  @override
  Future<Playlist> createPlaylist({
    required String name,
    required String description,
  }) => _request(
    '/playlists',
    (body) => mapPlaylist(PlaylistDto.fromJson(body)),
    method: 'POST',
    data: {'name': name, 'description': description, 'is_public': false},
  );
  @override
  Future<Playlist> updatePlaylist(
    int id, {
    required String name,
    required String description,
  }) => _request(
    '/playlists/$id',
    (body) => mapPlaylist(PlaylistDto.fromJson(body)),
    method: 'PATCH',
    data: {'name': name, 'description': description},
  );
  @override
  Future<void> addTrack(int id, String trackId) => _request<void>(
    '/playlists/$id/tracks',
    (_) {},
    method: 'POST',
    data: {'track_id': trackId},
  );
  @override
  Future<void> removeTrack(int id, String trackId) => _request<void>(
    '/playlists/$id/tracks/${Uri.encodeComponent(trackId)}',
    (_) {},
    method: 'DELETE',
  );
  @override
  Future<void> deletePlaylist(int id) =>
      _request<void>('/playlists/$id', (_) {}, method: 'DELETE');
}
