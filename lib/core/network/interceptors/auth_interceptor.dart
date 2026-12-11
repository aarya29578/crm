import 'package:crm_flutter/core/session/session_manager.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

/// Dio interceptor that attaches the JWT access token to protected requests
/// and delegates HTTP 401 session expiry to [SessionManager].
///
/// Extends [QueuedInterceptor] so async token reads and future token-refresh
/// flows execute sequentially without race conditions.
class AuthInterceptor extends QueuedInterceptor {
  /// Optional `RequestOptions.extra` key to explicitly mark a request as public:
  /// `Options(extra: {AuthInterceptor.requiresAuthKey: false})`
  static const String requiresAuthKey = 'requiresAuth';

  /// Safety-net list of public auth endpoints that never require a JWT header
  /// and should never trigger a 401 "Session Expired" logout.
  static const List<String> _publicPaths = <String>[
    '/auth/login',
    '/auth/signup',
    '/auth/register',
    '/auth/refresh',
  ];

  final SessionManager _sessionManager;

  AuthInterceptor({required SessionManager sessionManager})
      : _sessionManager = sessionManager;

  @override
  void onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final bool requiresAuth = _requiresAuth(options);
    bool bearerAttached = false;
    if (requiresAuth) {
      final String? token = await _sessionManager.getAccessToken();
      if (token != null && token.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer $token';

       //testing session expired or invalid token (backend throwing 500 instead of 401)
      //options.headers['Authorization'] = 'Bearer invalid_token_401_test';
        bearerAttached = true;
      }
    }
    if (kDebugMode) {
      debugPrint(
        '[AUTH-TRACE][NET] auth_onRequest | path=${options.path}, requiresAuth=$requiresAuth, bearerAttached=$bearerAttached',
      );
    }

    handler.next(options);
  }

  @override
  void onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final int? statusCode = err.response?.statusCode;
    final bool requiresAuth = _requiresAuth(err.requestOptions);

    if (kDebugMode) {
      debugPrint(
        '[AUTH-TRACE][NET] auth_onError | path=${err.requestOptions.path}, statusCode=$statusCode, requiresAuth=$requiresAuth',
      );
    }

    // Only trigger session expiry on 401s from protected endpoints.
    // A 401 on /auth/login means wrong credentials, not an expired session.
    if (statusCode == 401 && requiresAuth) {
      if (kDebugMode) {
        debugPrint(
          '[AUTH-TRACE][NET] auth_401_trigger | path=${err.requestOptions.path}, action=clearSession(isExpired=true)',
        );
      }
      await _sessionManager.clearSession(isExpired: true);
    }

    // Always forward the error so repositories can map it to ApiException
    // and controllers can cleanly stop loading indicators.
    handler.next(err);
  }

  /// Determines whether [options] targets a protected endpoint.
  bool _requiresAuth(RequestOptions options) {
    final Object? explicitFlag = options.extra[requiresAuthKey];
    if (explicitFlag is bool) {
      return explicitFlag;
    }

    // Strip any query string before matching the path suffix.
    final String normalizedPath =
        options.path.split('?').first.trim().toLowerCase();

    final bool isPublic = _publicPaths.any(
      (String publicPath) => normalizedPath.endsWith(publicPath),
    );
    return !isPublic;
  }
}