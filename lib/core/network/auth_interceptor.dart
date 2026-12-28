import 'package:dio/dio.dart';

import '../storage/secure_storage.dart';

typedef SessionExpiredCallback = Future<void> Function();

class AuthInterceptor extends Interceptor {
  AuthInterceptor({
    required this.dio,
    required this.secureStorage,
    required this.onSessionExpired,
    required this.onRefreshToken,
  });

  final Dio dio;
  final SecureStorageService secureStorage;
  final SessionExpiredCallback onSessionExpired;
  final Future<bool> Function(String refreshToken) onRefreshToken;

  @override
  void onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final token = await secureStorage.getAccessToken();
    if (token != null && token.isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    handler.next(options);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) async {
    final response = err.response;
    final requestOptions = err.requestOptions;
    final alreadyRetried = requestOptions.extra['auth_retried'] == true;

    if (response?.statusCode != 401 || alreadyRetried) {
      handler.next(err);
      return;
    }

    final refreshToken = await secureStorage.getRefreshToken();
    if (refreshToken == null || refreshToken.isEmpty) {
      await onSessionExpired();
      handler.next(err);
      return;
    }

    final refreshed = await onRefreshToken(refreshToken);
    if (!refreshed) {
      await onSessionExpired();
      handler.next(err);
      return;
    }

    final accessToken = await secureStorage.getAccessToken();
    if (accessToken == null || accessToken.isEmpty) {
      await onSessionExpired();
      handler.next(err);
      return;
    }

    requestOptions.extra['auth_retried'] = true;
    requestOptions.headers['Authorization'] = 'Bearer $accessToken';

    try {
      final response = await dio.fetch<dynamic>(requestOptions);
      handler.resolve(response);
    } on DioException catch (retryError) {
      handler.next(retryError);
    }
  }
}