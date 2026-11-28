import 'package:dio/dio.dart';

import '../errors/request_failure.dart';

final _retryDelaySecondsPattern = RegExp(r'^[0-9]+$');

RequestFailure mapDioFailure(DioException exception) {
  if (exception.error case final RequestFailure failure) return failure;
  final response = exception.response;
  final body = response?.data;
  final error = body is Map ? body['error'] : null;
  final code = error is Map ? error['code'] : null;
  final message = error is Map ? error['message'] : null;
  final details = error is Map ? error['details'] : null;
  final bodyRetrySeconds = details is Map ? details['retry_after'] : null;
  final retryHeader =
      response?.headers['retry-after']?.firstOrNull?.trim() ?? '';
  final headerRetrySeconds = _retryDelaySecondsPattern.hasMatch(retryHeader)
      ? int.tryParse(retryHeader, radix: 10)
      : null;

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
        _delayFromSeconds(headerRetrySeconds) ??
        _delayFromSeconds(bodyRetrySeconds),
  );
}

Duration? _delayFromSeconds(Object? seconds) {
  const maxSeconds = 9223372036854;
  return seconds is int && seconds >= 0 && seconds <= maxSeconds
      ? Duration(seconds: seconds)
      : null;
}
