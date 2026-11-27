import 'package:dio/dio.dart';

import '../core/network/dio_client.dart';

class AppDependencies {
  AppDependencies({required String? Function() readAccessToken})
    : dio = createDioClient(readAccessToken: readAccessToken);

  final Dio dio;

  void dispose() => dio.close(force: true);
}
