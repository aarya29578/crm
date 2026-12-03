/// Categorizes all possible API and network failures in the app.
enum ApiErrorType {
  /// No internet connection or DNS/socket failure.
  network,

  /// Request took too long to connect, send, or receive a response.
  timeout,

  /// HTTP 401: Missing, invalid, or expired JWT token.
  unauthorized,

  /// HTTP 403: Valid token, but user lacks permission for this action.
  forbidden,

  /// HTTP 404: Requested resource or endpoint does not exist.
  notFound,

  /// HTTP 400 / 422: Invalid input, validation error, or duplicate entry.
  badRequest,

  /// HTTP 500+: Backend server crash or maintenance.
  server,

  /// Request was intentionally cancelled (e.g., user left the screen).
  cancelled,

  /// Any unexpected error (e.g., broken JSON parsing).
  unknown,
}

/// Standardized, strongly-typed exception thrown by the networking layer.
///
/// UI controllers catch `on ApiException catch (e)` and display `e.message`
/// directly, instead of parsing raw Dio errors or strings.
class ApiException implements Exception {
  /// Clean, user-friendly message safe to show in a Snackbar or Dialog.
  final String message;

  /// Category of the error for programmatic handling in controllers.
  final ApiErrorType type;

  /// HTTP status code if the server responded (e.g., 400, 401, 500).
  /// `null` for offline/timeout errors.
  final int? statusCode;

  /// Raw underlying error kept strictly for developer logs/debugging.
  final Object? originalError;

  const ApiException({
    required this.message,
    required this.type,
    this.statusCode,
    this.originalError,
  });

  /// Convenience check for 401 session-expiry errors.
  bool get isUnauthorized =>
      type == ApiErrorType.unauthorized || statusCode == 401;

  /// Convenience check for offline/timeout errors (useful for showing Retry UI).
  bool get isNetworkIssue =>
      type == ApiErrorType.network || type == ApiErrorType.timeout;

  @override
  String toString() {
    return 'ApiException(type: $type, statusCode: $statusCode, message: $message)';
  }
}