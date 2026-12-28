import 'package:dio/dio.dart';

import '../config/app_config.dart';
import '../storage/secure_storage.dart';
import 'api_exception.dart';

class DioClient {
  DioClient({
    required SecureStorageService secureStorage,
    required void Function(String) onTokenRefreshed,
    required Future<void> Function() onSessionExpired,
  }) : _secureStorage = secureStorage,
       _onTokenRefreshed = onTokenRefreshed,
       _onSessionExpired = onSessionExpired {
    dio.options
      ..baseUrl = AppConfig.apiBaseUrl
      ..connectTimeout = const Duration(seconds: 15)
      ..receiveTimeout = const Duration(seconds: 15);
  }

  final Dio dio = Dio();
  final SecureStorageService _secureStorage;
  final void Function(String) _onTokenRefreshed;
  final Future<void> Function() _onSessionExpired;

  Future<T> request<T>(
    Future<Response<dynamic>> Function(Dio) send,
    T Function(dynamic, Dio) parse,
  ) async {
    try {
      final response = await send(dio);
      return parse(response.data, dio);
    } on DioException catch (error) {
      final statusCode = error.response?.statusCode;
      if (statusCode == 401) {
        await _onSessionExpired();
        throw const ApiException(
          message: 'Your session expired. Please sign in again.',
          action: ApiErrorAction.forceLogin,
        );
      }

      throw ApiException(
        message: error.response?.data is Map &&
                (error.response!.data as Map)['message'] is String
            ? (error.response!.data as Map)['message'] as String
            : 'Unable to connect to the server.',
      );
    }
  }

  Future<String?> getAccessToken() => _secureStorage.getAccessToken();

  void tokenRefreshed(String token) => _onTokenRefreshed(token);
}