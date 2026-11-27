import '../core/network/dio_client.dart';

class AppDependencies {
  AppDependencies({required String? Function() readAccessToken})
    : apiClient = DioClient(readAccessToken: readAccessToken);

  final DioClient apiClient;

  void dispose() => apiClient.close();
}
