import 'package:dio/dio.dart';
import '../config/app_config.dart';
import '../storage/secure_storage.dart';
import 'api_exception.dart';
import 'auth_interceptor.dart';

class DioClient {
  DioClient({
    required SecureStorageService secureStorage,
    required SessionExpiredCallback onSessionExpired,
    void Function(String newAccessToken)? onTokenRefreshed,
  }) : _dio = Dio(
          BaseOptions(
            baseUrl: AppConfig.baseUrl,
            connectTimeout: AppConfig.connectTimeout,
            receiveTimeout: AppConfig.receiveTimeout,
            headers: const {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
          ),
        ) {
    final refreshDio = Dio(
      BaseOptions(
        baseUrl: AppConfig.baseUrl,
        connectTimeout: AppConfig.connectTimeout,
        receiveTimeout: AppConfig.receiveTimeout,
        headers: const {'Content-Type': 'application/json'},
      ),
    );

    _dio.interceptors.add(
      AuthInterceptor(
        dio: _dio,
        secureStorage: secureStorage,
        onSessionExpired: onSessionExpired,
        onRefreshToken: (refreshToken) async {
          try {
            final res = await refreshDio.post(
              '/auth/refresh',
              data: {'refreshToken': refreshToken},
            );
            final data = res.data?['data'];
            if (data is Map<String, dynamic>) {
              final access = data['accessToken']?.toString();
              final refresh = data['refreshToken']?.toString();
              if (access != null && refresh != null) {
                await secureStorage.updateTokens(
                  accessToken: access,
                  refreshToken: refresh,
                );
                onTokenRefreshed?.call(access);
                return true;
              }
            }
            return false;
          } catch (_) {
            return false;
          }
        },
      ),
    );
  }

  final Dio _dio;
  Dio get dio => _dio;

  Future<T> request<T>(
    Future<Response<dynamic>> Function(Dio dio) call,
    T Function(dynamic data, Map<String, dynamic>? meta) parser,
  ) async {
    try {
      final response = await call(_dio);
      if (response.statusCode == 204 || response.data == null) {
        return parser(null, null);
      }

      final body = response.data;
      if (body is Map<String, dynamic>) {
        if (body['success'] == false) {
          final err = body['error'] as Map<String, dynamic>? ?? const {};
          throw ApiException(
            code: (err['code'] ?? 'UNKNOWN_ERROR').toString(),
            message: (err['message'] ?? 'Request failed.').toString(),
            statusCode: response.statusCode,
            details: err['details'],
            requestId: err['requestId']?.toString(),
          );
        }
        final meta = body['meta'] is Map<String, dynamic>
            ? body['meta'] as Map<String, dynamic>
            : null;
        return parser(body['data'], meta);
      }

      return parser(body, null);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }
}
