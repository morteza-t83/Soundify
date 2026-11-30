import 'package:dio/dio.dart';

import '../../../core/errors/request_failure.dart';
import '../../../core/models/track.dart';
import '../../../core/network/auth_interceptor.dart';
import '../../../core/network/dio_client.dart';
import '../../catalog/dtos/track_dto.dart';
import '../../catalog/mappers/track_mapper.dart';
import 'favorites_repository.dart';

class ApiFavoritesRepository implements FavoritesRepository {
  ApiFavoritesRepository(this._client);
  final DioClient _client;

  @override
  Future<List<Track>> listFavorites() async {
    final tracks = <Track>[];
    var page = 1;
    while (true) {
      final response = await _client.request<Object?>(
        '/favorites',
        queryParameters: {'page': page},
        options: Options(extra: {AuthInterceptor.requiresAuthKey: true}),
      );
      try {
        final body = response.data;
        if (body is! Map<String, dynamic> ||
            body['results'] is! List ||
            (body['next'] != null && body['next'] is! String)) {
          throw const FormatException('Invalid favorites list');
        }
        tracks.addAll(
          (body['results'] as List).map((item) {
            if (item is! Map<String, dynamic>) {
              throw const FormatException('Invalid favorite');
            }
            return mapTrack(TrackDto.fromJson({...item, 'is_favorite': true}));
          }),
        );
        if (body['next'] == null) return tracks;
        final next = int.tryParse(
          Uri.parse(body['next'] as String).queryParameters['page'] ?? '',
        );
        if (next == null || next <= page) {
          throw const FormatException('Invalid next page');
        }
        page = next;
      } on FormatException {
        throw RequestFailure(
          kind: RequestFailureKind.unexpected,
          statusCode: response.statusCode,
        );
      }
    }
  }

  @override
  Future<void> setLiked(String trackId, bool liked) async {
    await _client.request<Object?>(
      liked ? '/favorites' : '/favorites/${Uri.encodeComponent(trackId)}',
      data: liked ? {'track_id': trackId} : null,
      options: Options(
        method: liked ? 'POST' : 'DELETE',
        extra: {AuthInterceptor.requiresAuthKey: true},
      ),
    );
  }
}
