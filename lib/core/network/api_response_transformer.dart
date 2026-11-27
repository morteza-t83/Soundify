import 'dart:io';

import 'package:dio/dio.dart';

class ApiResponseTransformer extends BackgroundTransformer {
  @override
  Future<dynamic> transformResponse(
    RequestOptions options,
    ResponseBody responseBody,
  ) async {
    try {
      return await super.transformResponse(options, responseBody);
    } catch (error, stackTrace) {
      if (error is! DioException &&
          error is! FormatException &&
          error is! IOException) {
        rethrow;
      }
      final statusCode = responseBody.statusCode;
      final response = Response<void>(
        requestOptions: options,
        statusCode: statusCode,
        headers: Headers.fromMap(responseBody.headers),
      );
      if (error is DioException) {
        if (error.response != null) {
          rethrow;
        }
        throw error.copyWith(response: response);
      }
      throw DioException(
        requestOptions: options,
        response: response,
        type: switch (error) {
          IOException() => DioExceptionType.connectionError,
          FormatException() when !options.validateStatus(statusCode) =>
            DioExceptionType.badResponse,
          _ => DioExceptionType.unknown,
        },
        error: error,
        stackTrace: stackTrace,
      );
    }
  }
}
