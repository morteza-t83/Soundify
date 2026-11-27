import 'dart:io';

import 'package:dio/dio.dart';

import '../errors/request_failure.dart';
import 'auth_interceptor.dart';

const soundifyApiBaseUrl = 'https://soundify.easyfound.ir/api/v1';
final _retryDelaySecondsPattern = RegExp(r'^[0-9]+$');
final _httpDatePattern = RegExp(
  r'^(?:[a-z]{3}, [0-9]{2} [a-z]{3} [0-9]{4} |'
  r'[a-z]+, [0-9]{2}-[a-z]{3}-[0-9]{2} |'
  r'[a-z]{3} [a-z]{3} (?: [0-9]|[0-9]{2}) )'
  r'[0-9]{2}:[0-9]{2}:[0-9]{2} (?:GMT|[0-9]{4})$',
  caseSensitive: false,
);
final _httpDateFieldsSeparator = RegExp(r'[ ,:-]+');

class DioClient {
  DioClient({
    required String? Function() readAccessToken,
    HttpClientAdapter? adapter,
    this._now = DateTime.now,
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
  final DateTime Function() _now;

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
      Error.throwWithStackTrace(_toRequestFailure(exception, _now), stackTrace);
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

RequestFailure _toRequestFailure(
  DioException exception,
  DateTime Function() now,
) {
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
        _parseRetryAfter(retryHeader, now) ??
        _delayFromSeconds(bodyRetrySeconds),
  );
}

Duration? _parseRetryAfter(String? header, DateTime Function() now) {
  if (header == null) {
    return null;
  }
  final value = header.trim();
  if (_retryDelaySecondsPattern.hasMatch(value)) {
    return _delayFromSeconds(int.tryParse(value, radix: 10));
  }
  if (!_httpDatePattern.hasMatch(value)) {
    return null;
  }

  try {
    var date = HttpDate.parse(value);
    final fields = value.split(_httpDateFieldsSeparator);
    final hasWeekdayComma = value.contains(',');
    final dayField = fields[hasWeekdayComma ? 1 : 2];
    final hourIndex = hasWeekdayComma ? 4 : 3;
    final currentTime = now().toUtc();
    if (value.contains('-')) {
      final cutoff = currentTime.copyWith(year: currentTime.year + 50);
      final cutoffCentury = cutoff.year ~/ 100 * 100;
      date = date.copyWith(year: cutoffCentury + date.year);
      if (date.isAfter(cutoff)) {
        date = date.copyWith(year: date.year - 100);
      }
    }
    if (date.day != int.parse(dayField) ||
        date.hour != int.parse(fields[hourIndex]) ||
        date.minute != int.parse(fields[hourIndex + 1]) ||
        date.second != int.parse(fields[hourIndex + 2])) {
      return null;
    }
    final delay = date.difference(currentTime);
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
