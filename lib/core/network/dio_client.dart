import 'package:dio/dio.dart';

import '../errors/request_failure.dart';
import 'auth_interceptor.dart';

const soundifyApiBaseUrl = 'https://soundify.easyfound.ir/api/v1';

Dio createDioClient({required String? Function() readAccessToken}) {
  final dio = Dio(
    BaseOptions(
      baseUrl: soundifyApiBaseUrl,
      connectTimeout: const Duration(seconds: 10),
      sendTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 15),
      followRedirects: false,
    ),
  );
  dio.interceptors.addAll([
    AuthInterceptor(
      apiUri: Uri.parse(soundifyApiBaseUrl),
      readAccessToken: readAccessToken,
    ),
    InterceptorsWrapper(
      onError: (exception, handler) {
        handler.next(exception.copyWith(error: _toRequestFailure(exception)));
      },
    ),
  ]);
  return dio;
}

RequestFailure _toRequestFailure(DioException exception) {
  final response = exception.response;
  final body = response?.data;
  final error = body is Map ? body['error'] : null;
  final code = error is Map ? error['code'] : null;
  final message = error is Map ? error['message'] : null;
  final details = error is Map ? error['details'] : null;
  final retrySeconds = details is Map ? details['retry_after'] : null;
  final retryHeader = response?.headers['retry-after']?.firstOrNull;
  final seconds = int.tryParse(retryHeader ?? '') ?? retrySeconds;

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
    retryAfter: seconds is int && seconds >= 0
        ? Duration(seconds: seconds)
        : null,
  );
}
