import '../core/network/dio_client.dart';

const soundifyApiBaseUrl = String.fromEnvironment(
  'SOUNDIFY_API_BASE_URL',
  defaultValue: 'https://soundify.easyfound.ir/api/v1',
);

class AppDependencies {
  AppDependencies({required String? Function() readAccessToken})
    : apiClient = DioClient(
        baseUrl: soundifyApiBaseUrl,
        readAccessToken: readAccessToken,
      );

  final DioClient apiClient;

  void dispose() => apiClient.close();
}
