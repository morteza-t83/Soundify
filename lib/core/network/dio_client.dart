import 'dart:io';

import 'package:dio/dio.dart';

import '../errors/request_failure.dart';
import 'auth_interceptor.dart';

const soundifyApiBaseUrl = 'https://soundify.easyfound.ir/api/v1';
final _retryDelaySecondsPattern = RegExp(r'^[0-9]+$');

class DioClient {
  DioClient({
    required String? Function() readAccessToken,
    HttpClientAdapter? adapter,
  }) : _dio = Dio(
         BaseOptions(
           baseUrl: soundifyApiBaseUrl,
           connectTimeout: const Duration(seconds: 10),
           sendTimeout: const Duration(seconds: 15),
           receiveTimeout: const Duration(seconds: 15),
           followRedirects: false,
         ),
       ) {
    if (adapter != null) {
      _dio.httpClientAdapter = adapter;
    }
    _dio.transformer = _ApiResponseTransformer();
    _dio.interceptors.add(
      AuthInterceptor(
        apiUri: Uri.parse(soundifyApiBaseUrl),
        readAccessToken: readAccessToken,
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
      Error.throwWithStackTrace(_toRequestFailure(exception), stackTrace);
    }
  }

  void close() => _dio.close(force: true);
}

class _ApiResponseTransformer extends BackgroundTransformer {
  @override
  Future<dynamic> transformResponse(
    RequestOptions options,
    ResponseBody responseBody,
  ) async {
    try {
      return await super.transformResponse(options, responseBody);
    } on FormatException catch (error, stackTrace) {
      final statusCode = responseBody.statusCode;
      throw DioException(
        requestOptions: options,
        response: Response<void>(
          requestOptions: options,
          statusCode: statusCode,
          headers: Headers.fromMap(responseBody.headers),
        ),
        type: options.validateStatus(statusCode)
            ? DioExceptionType.unknown
            : DioExceptionType.badResponse,
        error: error,
        stackTrace: stackTrace,
      );
    }
  }
}

RequestFailure _toRequestFailure(DioException exception) {
  final response = exception.response;
  final body = response?.data;
  final error = body is Map ? body['error'] : null;
  final code = error is Map ? error['code'] : null;
  final message = error is Map ? error['message'] : null;
  final details = error is Map ? error['details'] : null;
  final bodyRetrySeconds = details is Map ? details['retry_after'] : null;
  final retryHeader = response?.headers['retry-after']?.firstOrNull;

  final kind = switch (exception.type) {
    DioExceptionType.connectionTimeout ||
    DioExceptionType.sendTimeout ||
    DioExceptionType.receiveTimeout ||
    DioExceptionType.transformTimeout => RequestFailureKind.timeout,
    DioExceptionType.connectionError ||
    DioExceptionType.badCertificate => RequestFailureKind.connection,
    DioExceptionType.badResponse => RequestFailureKind.response,
    DioExceptionType.cancel => RequestFailureKind.cancelled,
    DioExceptionType.unknown => RequestFailureKind.unexpected,
  };

  return RequestFailure(
    kind: kind,
    statusCode: response?.statusCode,
    code: code is String ? code : null,
    message: message is String ? message : null,
    retryAfter:
        _parseRetryAfter(retryHeader) ?? _delayFromSeconds(bodyRetrySeconds),
  );
}

Duration? _parseRetryAfter(String? header) {
  if (header == null) {
    return null;
  }
  final value = header.trim();
  if (_retryDelaySecondsPattern.hasMatch(value)) {
    return _delayFromSeconds(int.tryParse(value, radix: 10));
  }

  try {
    final delay = HttpDate.parse(value).difference(DateTime.now());
    return delay.isNegative ? Duration.zero : delay;
  } on HttpException {
    return null;
  } on FormatException {
    return null;
  }
}

Duration? _delayFromSeconds(Object? seconds) {
  const maxSeconds = 0x7fffffffffffffff ~/ Duration.microsecondsPerSecond;
  return seconds is int && seconds >= 0 && seconds <= maxSeconds
      ? Duration(seconds: seconds)
      : null;
}
