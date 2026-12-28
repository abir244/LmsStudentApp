enum ApiErrorAction { forceLogin }

class ApiException implements Exception {
  const ApiException({
    required this.message,
    this.action,
    this.fieldErrors = const {},
  });

  final String message;
  final ApiErrorAction? action;
  final Map<String, String> fieldErrors;

  @override
  String toString() => message;
}