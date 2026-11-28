import 'package:dio/dio.dart';

class AuthInterceptor extends Interceptor {
  AuthInterceptor({
    required this._apiUri,
    required this._readAccessToken,
    required this._replay,
    this._refreshAccessToken,
    this._readSessionVersion,
  }) : _apiPath = _apiUri.path.replaceFirst(RegExp(r'/+$'), '') {
    if (_refreshAccessToken != null && _readSessionVersion == null) {
      throw ArgumentError(
        'readSessionVersion is required when refreshAccessToken is enabled',
      );
    }
  }

  static const requiresAuthKey = 'soundify.requiresAuth';
  static const _sentTokenKey = 'soundify.sentToken';
  static const _replayedKey = 'soundify.replayed';
  static const _sessionVersionKey = 'soundify.sessionVersion';

  final Uri _apiUri;
  final String _apiPath;
  final String? Function() _readAccessToken;
  final Future<String?> Function(String)? _refreshAccessToken;
  final Future<Response<Object?>> Function(RequestOptions) _replay;
  final int Function()? _readSessionVersion;

  bool _isEligible(RequestOptions options) =>
      options.extra[requiresAuthKey] == true &&
      options.uri.origin == _apiUri.origin &&
      options.uri.path.startsWith('$_apiPath/') &&
      options.uri.path != '$_apiPath/auth/token/refresh' &&
      options.uri.path != '$_apiPath/auth/logout';

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    if (options.extra[_replayedKey] == true) {
      final token = _readAccessToken();
      if (options.extra[_sessionVersionKey] != _readSessionVersion?.call() ||
          token == null ||
          options.headers['authorization'] != 'Bearer $token') {
        handler.reject(
          DioException.requestCancelled(
            requestOptions: options,
            reason: 'Session changed before replay',
          ),
        );
        return;
      }
    }
    if (_isEligible(options) && !options.headers.containsKey('authorization')) {
      final token = _readAccessToken();
      if (token != null && token.isNotEmpty) {
        options.headers['authorization'] = 'Bearer $token';
        options.extra[_sentTokenKey] = token;
        options.extra[_sessionVersionKey] = _readSessionVersion?.call();
      }
    }
    handler.next(options);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) async {
    final options = err.requestOptions;
    final refresh = _refreshAccessToken;
    final sentToken = options.extra[_sentTokenKey];
    if (err.response?.statusCode != 401 ||
        !_isEligible(options) ||
        options.extra[_replayedKey] == true ||
        options.extra[_sessionVersionKey] != _readSessionVersion?.call() ||
        sentToken is! String ||
        refresh == null) {
      handler.next(err);
      return;
    }
    try {
      final token = await refresh(sentToken);
      if (token == null ||
          token != _readAccessToken() ||
          options.extra[_sessionVersionKey] != _readSessionVersion?.call()) {
        handler.next(err);
        return;
      }
      final response = await _replay(
        options.copyWith(
          headers: {...options.headers, 'authorization': 'Bearer $token'},
          extra: {...options.extra, _replayedKey: true},
        ),
      );
      handler.resolve(response);
    } on DioException catch (failure) {
      handler.next(failure);
    } catch (failure, stackTrace) {
      handler.next(
        DioException(
          requestOptions: options,
          error: failure,
          stackTrace: stackTrace,
        ),
      );
    }
  }
}
