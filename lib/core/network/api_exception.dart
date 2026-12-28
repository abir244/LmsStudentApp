import 'package:dio/dio.dart';

enum ApiErrorAction {
  refreshAndRetry,
  forceLogin,
  resetSyncCursor,
  reRequestMediaUrl,
  removeLocalCopy,
  hideFeature,
  startCheckout,
  retryWithBackoff,
  waitRetryAfter,
  showFieldErrors,
  showMessage,
}

class ApiException implements Exception {
  const ApiException({
    required this.code,
    required this.message,
    this.statusCode,
    this.details,
    this.requestId,
    this.retryAfterSeconds,
    this.isNetworkError = false,
  });

  final String code;
  final String message;
  final int? statusCode;
  final dynamic details;
  final String? requestId;
  final int? retryAfterSeconds;
  final bool isNetworkError;

  bool get isOffline =>
      isNetworkError || code == 'NETWORK_ERROR' || code == 'TIMEOUT';

  ApiErrorAction get action {
    if (isOffline) return ApiErrorAction.retryWithBackoff;

    switch (code) {
      case 'TOKEN_EXPIRED':
        return ApiErrorAction.refreshAndRetry;

      case 'TOKEN_MISSING':
      case 'TOKEN_INVALID':
      case 'SESSION_REVOKED':
      case 'REFRESH_TOKEN_INVALID':
      case 'REFRESH_TOKEN_REUSED':
        return ApiErrorAction.forceLogin;

      case 'INVALID_CURSOR':
        return ApiErrorAction.resetSyncCursor;

      case 'MEDIA_URL_EXPIRED':
        return ApiErrorAction.reRequestMediaUrl;

      case 'NOT_FOUND':
        return ApiErrorAction.removeLocalCopy;

      case 'FEATURE_NOT_CONFIGURED':
        return ApiErrorAction.hideFeature;

      case 'PAYMENT_REQUIRED':
        return ApiErrorAction.startCheckout;

      case 'RATE_LIMITED':
        return ApiErrorAction.waitRetryAfter;

      case 'INTERNAL_ERROR':
      case 'PAYMENT_GATEWAY_ERROR':
        return ApiErrorAction.retryWithBackoff;

      case 'VALIDATION_ERROR':
      case 'COURSE_EMPTY':
      case 'INVALID_MEDIA':
      case 'INVALID_ORDER':
      case 'CODE_INVALID':
        return ApiErrorAction.showFieldErrors;

      default:
        return ApiErrorAction.showMessage;
    }
  }

  Map<String, String> get fieldErrors {
    if (details is! List) return const {};
    final map = <String, String>{};
    for (final item in details as List) {
      if (item is Map && item['field'] != null) {
        map[item['field'].toString()] =
            (item['message'] ?? 'Invalid value').toString();
      }
    }
    return map;
  }

  factory ApiException.fromDioException(DioException e) {
    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.sendTimeout ||
        e.type == DioExceptionType.receiveTimeout) {
      return const ApiException(
        code: 'TIMEOUT',
        message: 'Connection timed out. Please try again.',
        isNetworkError: true,
      );
    }

    if (e.type == DioExceptionType.connectionError) {
      return const ApiException(
        code: 'NETWORK_ERROR',
        message: 'No internet connection. Showing saved data.',
        isNetworkError: true,
      );
    }

    final response = e.response;
    final statusCode = response?.statusCode;
    final retryAfterHeader = response?.headers.value('retry-after');
    final retryAfter =
        retryAfterHeader != null ? int.tryParse(retryAfterHeader) : null;

    final body = response?.data;
    if (body is Map<String, dynamic>) {
      final err = body['error'];
      if (err is Map<String, dynamic>) {
        return ApiException(
          code: (err['code'] ?? 'UNKNOWN_ERROR').toString(),
          message: (err['message'] ?? 'Something went wrong.').toString(),
          statusCode: statusCode,
          details: err['details'],
          requestId: err['requestId']?.toString(),
          retryAfterSeconds: retryAfter,
        );
      }
    }

    return ApiException(
      code: 'HTTP_${statusCode ?? 0}',
      message: e.message ?? 'Unexpected server error.',
      statusCode: statusCode,
      retryAfterSeconds: retryAfter,
    );
  }

  @override
  String toString() => 'ApiException($code, status: $statusCode): $message';
}
