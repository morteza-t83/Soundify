import 'package:dio/dio.dart';

import '../../../core/errors/request_failure.dart';
import '../../../core/models/page_result.dart';
import '../../../core/models/track.dart';
import '../../../core/network/auth_interceptor.dart';
import '../../../core/network/dio_client.dart';
import '../dtos/track_dto.dart';
import '../mappers/track_mapper.dart';
import 'catalog_repository.dart';

class ApiCatalogRepository implements CatalogRepository {
  ApiCatalogRepository(this._client);
  final DioClient _client;

  @override
  Future<Track> getTrack(String id) async {
    final response = await _client.request<Object?>(
      '/tracks/${Uri.encodeComponent(id)}',
      options: Options(extra: {AuthInterceptor.requiresAuthKey: true}),
    );
    try {
      return mapTrack(TrackDto.fromJson(response.data));
    } on FormatException {
      throw RequestFailure(
        kind: RequestFailureKind.unexpected,
        statusCode: response.statusCode,
      );
    }
  }

  @override
  Future<PageResult<Track>> listTracks({
    int page = 1,
    String? query,
    String? artist,
  }) => _list('/tracks', {'page': page, 'q': ?query, 'artist': ?artist});

  @override
  Future<PageResult<Track>> listFeaturedTracks({int page = 1}) =>
      _list('/tracks/featured', {'page': page});

  Future<PageResult<Track>> _list(
    String path,
    Map<String, dynamic> parameters,
  ) async {
    final response = await _client.request<Object?>(
      path,
      queryParameters: parameters,
      options: Options(extra: {AuthInterceptor.requiresAuthKey: true}),
    );
    try {
      final body = response.data;
      if (body is! Map<String, dynamic> ||
          body['results'] is! List ||
          (body['next'] != null && body['next'] is! String)) {
        throw const FormatException('Invalid catalog page');
      }
      int? nextPage;
      if (body['next'] != null) {
        nextPage = int.tryParse(
          Uri.parse(body['next'] as String).queryParameters['page'] ?? '',
        );
        if (nextPage == null || nextPage <= (parameters['page'] as int)) {
          throw const FormatException('Invalid next page');
        }
      }
      return PageResult(
        items: (body['results'] as List)
            .map((item) => mapTrack(TrackDto.fromJson(item)))
            .toList(),
        nextPage: nextPage,
      );
    } on FormatException {
      throw RequestFailure(
        kind: RequestFailureKind.unexpected,
        statusCode: response.statusCode,
      );
    }
  }
}
