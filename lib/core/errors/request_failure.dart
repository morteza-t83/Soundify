enum RequestFailureKind { timeout, connection, response, cancelled, unexpected }

class RequestFailure implements Exception {
  const RequestFailure({
    required this.kind,
    this.statusCode,
    this.code,
    this.message,
    this.retryAfter,
  });

  final RequestFailureKind kind;
  final int? statusCode;
  final String? code;
  final String? message;
  final Duration? retryAfter;
}
