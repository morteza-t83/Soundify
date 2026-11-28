import 'package:dio/dio.dart';

import 'api_response_transformer.dart';
import 'auth_interceptor.dart';
import 'dio_failure_mapper.dart';

class DioClient {
  DioClient({
    required String baseUrl,
    required String? Function() readAccessToken,
    Future<String?> Function(String)? refreshAccessToken,
    int Function()? readSessionVersion,
    HttpClientAdapter? adapter,
  }) : _dio = Dio(
         BaseOptions(
           baseUrl: baseUrl.endsWith('/') ? baseUrl : '$baseUrl/',
           connectTimeout: const Duration(seconds: 10),
           sendTimeout: const Duration(seconds: 15),
           receiveTimeout: const Duration(seconds: 15),
           followRedirects: false,
         ),
       ) {
    if (adapter != null) {
      _dio.httpClientAdapter = adapter;
    }
    _dio.transformer = ApiResponseTransformer();
    _dio.interceptors.add(
      AuthInterceptor(
        apiUri: Uri.parse(baseUrl),
        readAccessToken: readAccessToken,
        refreshAccessToken: refreshAccessToken,
        readSessionVersion: readSessionVersion,
        replay: _dio.fetch<dynamic>,
      ),
    );
  }

  final Dio _dio;

  Future<Response<T>> request<T>(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    try {
      return await _dio.request<T>(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
      );
    } on DioException catch (exception, stackTrace) {
      Error.throwWithStackTrace(mapDioFailure(exception), stackTrace);
    }
  }

  void close() => _dio.close(force: true);
}
