import 'package:crm_flutter/core/config/app_config.dart';
import 'package:crm_flutter/core/network/interceptors/auth_interceptor.dart';
import 'package:crm_flutter/core/network/interceptors/campaign_interceptor.dart';
import 'package:crm_flutter/core/session/session_manager.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

/// Centralized, configured HTTP client for the CRM app.
///
/// Owns [BaseOptions] (baseUrl, timeouts, JSON content type) and registers
/// interceptors in strict execution order:
/// 1. [AuthInterceptor] (Bearer token & 401 session expiry)
/// 2. [CampaignInterceptor] (`?campaign=...` on non-auth business calls)
/// 3. [LogInterceptor] (debug-only, registered LAST so final headers/params log)
class DioClient {
  final Dio _dio;

  DioClient({
    required SessionManager sessionManager,
    required CampaignProvider campaignProvider,
  }) : _dio = _buildDio(
          sessionManager: sessionManager,
          campaignProvider: campaignProvider,
        );

  /// Exposes the configured [Dio] instance for data sources and legacy bridges.
  Dio get dio => _dio;

  static Dio _buildDio({
    required SessionManager sessionManager,
    required CampaignProvider campaignProvider,
  }) {
    final Dio dio = Dio(
      BaseOptions(
        baseUrl: AppConfig.baseUrl,
        connectTimeout: AppConfig.connectTimeout,
        receiveTimeout: AppConfig.receiveTimeout,
        sendTimeout: AppConfig.sendTimeout,
        // Use `contentType` (NOT `headers['Content-Type']`) so Dio 5 cleanly
        // switches to `multipart/form-data; boundary=...` on FormData uploads.
        contentType: Headers.jsonContentType,
        headers: const <String, dynamic>{
          'Accept': 'application/json',
        },
        responseType: ResponseType.json,
      ),
    );

    dio.interceptors.addAll(<Interceptor>[
      AuthInterceptor(sessionManager: sessionManager),
      CampaignInterceptor(campaignProvider: campaignProvider),
      if (kDebugMode)
        LogInterceptor(
          request: true,
          requestHeader: true,
          requestBody: true,
          responseHeader: false,
          responseBody: true,
          error: true,
          logPrint: (Object object) => debugPrint(object.toString()),
        ),
    ]);

    return dio;
  }
}