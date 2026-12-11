import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import 'package:crm_flutter/core/network/interceptors/auth_interceptor.dart';
import 'package:crm_flutter/core/network/interceptors/campaign_interceptor.dart';
import 'package:crm_flutter/features/auth/data/models/auth_response_model.dart';
import 'package:crm_flutter/features/auth/data/models/login_request_model.dart';
import 'package:crm_flutter/features/auth/data/models/register_request_model.dart';

/// Contract for all remote HTTP authentication requests.
abstract interface class AuthRemoteDataSource {
  /// Sends `POST /auth/login` and returns the parsed [AuthResponseModel].
  Future<AuthResponseModel> login(LoginRequestModel request);

  /// Sends `POST /auth/signup` to create a new user account.
  Future<void> register(RegisterRequestModel request);

  /// Sends `POST /auth/logout` with the active Bearer token.
  Future<void> logout();
}

/// Concrete Dio-backed implementation of [AuthRemoteDataSource].
///
/// Expects a pre-configured [Dio] instance from `DioClient` (with `baseUrl`,
/// timeouts, `AuthInterceptor`, and `CampaignInterceptor` already attached).
class AuthRemoteDataSourceImpl implements AuthRemoteDataSource {
  final Dio _dio;

  const AuthRemoteDataSourceImpl(this._dio);

  static const String _loginPath = '/auth/login';
  static const String _signupPath = '/auth/signup';
  static const String _logoutPath = '/auth/logout';

  @override
  Future<AuthResponseModel> login(LoginRequestModel request) async {
    if (kDebugMode) {
      debugPrint('[AUTH-TRACE][AUTH-DATA] remote_login_start | path=$_loginPath');
    }
    final Response<dynamic> response = await _dio.post<dynamic>(
      _loginPath,
      data: request.toJson(),
      options: Options(
        extra: const <String, dynamic>{
          AuthInterceptor.requiresAuthKey: false,
          CampaignInterceptor.includeCampaignKey: false,
        },
      ),
    );
    if (kDebugMode) {
      debugPrint('[AUTH-TRACE][AUTH-DATA] remote_login_response | statusCode=${response.statusCode}');
    }

    final dynamic data = response.data;
    if (data is! Map) {
      throw const FormatException(
        'Invalid login response: expected a JSON object.',
      );
    }

    return AuthResponseModel.fromJson(Map<String, dynamic>.from(data));
  }

  @override
  Future<void> register(RegisterRequestModel request) async {
    if (kDebugMode) {
      debugPrint('[AUTH-TRACE][AUTH-DATA] remote_register_start | path=$_signupPath');
    }
    final Response<dynamic> response = await _dio.post<dynamic>(
      _signupPath,
      data: request.toJson(),
      options: Options(
        extra: const <String, dynamic>{
          AuthInterceptor.requiresAuthKey: false,
          CampaignInterceptor.includeCampaignKey: false,
        },
      ),
    );
    if (kDebugMode) {
      debugPrint('[AUTH-TRACE][AUTH-DATA] remote_register_response | statusCode=${response.statusCode}');
    }

    final dynamic data = response.data;
    if (data is Map && data['status'] != null) {
      final String status = data['status'].toString().trim().toLowerCase();
      if (status != 'success') {
        final String message =
            data['message']?.toString().trim() ?? 'Registration failed.';
        throw FormatException(message);
      }
    }
  }

  @override
  Future<void> logout() async {
    if (kDebugMode) {
      debugPrint('[AUTH-TRACE][AUTH-DATA] remote_logout_start | path=$_logoutPath');
    }
    final Response<dynamic> response = await _dio.post<dynamic>(
      _logoutPath,
      options: Options(
        extra: const <String, dynamic>{
          // Keep AuthInterceptor enabled (default true) so Bearer token is sent.
          CampaignInterceptor.includeCampaignKey: false,
        },
      ),
    );
    if (kDebugMode) {
      debugPrint('[AUTH-TRACE][AUTH-DATA] remote_logout_response | statusCode=${response.statusCode}');
    }
  }
}