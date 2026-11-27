import 'package:dio/dio.dart';

class AuthInterceptor extends Interceptor {
  AuthInterceptor({required this._apiUri, required this._readAccessToken});

  static const requiresAuthKey = 'soundify.requiresAuth';

  final Uri _apiUri;
  final String? Function() _readAccessToken;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    if (options.extra[requiresAuthKey] == true &&
        options.uri.isScheme(_apiUri.scheme) &&
        options.uri.origin == _apiUri.origin &&
        !options.headers.containsKey('authorization')) {
      final token = _readAccessToken();
      if (token != null && token.isNotEmpty) {
        options.headers['authorization'] = 'Bearer $token';
      }
    }
    handler.next(options);
  }
}
