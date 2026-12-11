import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import 'package:crm_flutter/core/error/api_exception.dart';
import 'package:crm_flutter/core/error/dio_error_mapper.dart';
import 'package:crm_flutter/core/session/session_manager.dart';
import 'package:crm_flutter/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:crm_flutter/features/auth/data/models/auth_response_model.dart';
import 'package:crm_flutter/features/auth/data/models/login_request_model.dart';
import 'package:crm_flutter/features/auth/data/models/register_request_model.dart';
import 'package:crm_flutter/features/auth/domain/entities/auth_session_entity.dart';
import 'package:crm_flutter/features/auth/domain/repositories/auth_repository.dart';

/// Concrete implementation of [AuthRepository].
///
/// Coordinates [AuthRemoteDataSource] for HTTP requests, [SessionManager] for
/// secure token & user profile persistence, and [DioErrorMapper] so upper layers
/// only ever deal with typed [ApiException] errors.
class AuthRepositoryImpl implements AuthRepository {
  final AuthRemoteDataSource _remoteDataSource;
  final SessionManager _sessionManager;

  const AuthRepositoryImpl({
    required AuthRemoteDataSource remoteDataSource,
    required SessionManager sessionManager,
  })  : _remoteDataSource = remoteDataSource,
        _sessionManager = sessionManager;

  @override
  Future<AuthSessionEntity> login({
    required String email,
    required String password,
  }) async {
    if (kDebugMode) {
      debugPrint('[AUTH-TRACE][AUTH-DATA] repo_login_start | email=$email');
    }
    try {
      final LoginRequestModel request = LoginRequestModel(
        email: email,
        password: password,
      );

      final AuthResponseModel response = await _remoteDataSource.login(request);
      final AuthSessionEntity session = response.toSessionEntity();

      if (!response.isSuccess || !session.isValid) {
        throw ApiException(
          message: response.message ?? 'Invalid login response from server.',
          type: ApiErrorType.unknown,
        );
      }

      await _sessionManager.startSession(
        accessToken: session.token,
        refreshToken: session.refreshToken,
        userId: session.user.id,
        name: session.user.name,
        email: session.user.email,
        phone: session.user.phone,
        campaign: session.user.campaign,
        role: session.user.role,
        tenant: session.user.tenant,
        permissions: session.user.permissions,
      );

      if (kDebugMode) {
        debugPrint(
          '[AUTH-TRACE][AUTH-DATA] repo_login_success | userId=${session.user.id}, hasToken=${session.token.isNotEmpty}, tokenLen=${session.token.length}',
        );
      }
      return session;
    } on ApiException catch (e) {
      if (kDebugMode) {
        debugPrint('[AUTH-TRACE][AUTH-DATA] repo_login_error | errorType=ApiException, apiType=${e.type}, statusCode=${e.statusCode}');
      }
      rethrow;
    } on DioException catch (e) {
      if (kDebugMode) {
        debugPrint('[AUTH-TRACE][AUTH-DATA] repo_login_error | errorType=DioException, dioType=${e.type}, statusCode=${e.response?.statusCode}');
      }
      throw DioErrorMapper.fromDioException(e);
    } on FormatException catch (e) {
      if (kDebugMode) {
        debugPrint('[AUTH-TRACE][AUTH-DATA] repo_login_error | errorType=FormatException');
      }
      throw ApiException(
        message: e.message,
        type: ApiErrorType.unknown,
        originalError: e,
      );
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[AUTH-TRACE][AUTH-DATA] repo_login_error | errorType=${e.runtimeType}');
      }
      throw DioErrorMapper.fromObject(e);
    }
  }

  @override
  Future<void> register({
    required String name,
    required String tenantName,
    required String email,
    required String password,
  }) async {
    if (kDebugMode) {
      debugPrint('[AUTH-TRACE][AUTH-DATA] repo_register_start | email=$email, tenantName=$tenantName');
    }
    try {
      final RegisterRequestModel request = RegisterRequestModel(
        name: name,
        tenantName: tenantName,
        email: email,
        password: password,
      );

      await _remoteDataSource.register(request);
      if (kDebugMode) {
        debugPrint('[AUTH-TRACE][AUTH-DATA] repo_register_success | email=$email');
      }
    } on ApiException catch (e) {
      if (kDebugMode) {
        debugPrint('[AUTH-TRACE][AUTH-DATA] repo_register_error | errorType=ApiException, apiType=${e.type}, statusCode=${e.statusCode}');
      }
      rethrow;
    } on DioException catch (e) {
      if (kDebugMode) {
        debugPrint('[AUTH-TRACE][AUTH-DATA] repo_register_error | errorType=DioException, dioType=${e.type}, statusCode=${e.response?.statusCode}');
      }
      throw DioErrorMapper.fromDioException(e);
    } on FormatException catch (e) {
      if (kDebugMode) {
        debugPrint('[AUTH-TRACE][AUTH-DATA] repo_register_error | errorType=FormatException');
      }
      throw ApiException(
        message: e.message,
        type: ApiErrorType.unknown,
        originalError: e,
      );
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[AUTH-TRACE][AUTH-DATA] repo_register_error | errorType=${e.runtimeType}');
      }
      throw DioErrorMapper.fromObject(e);
    }
  }

  @override
  Future<void> logout({bool callBackend = true}) async {
    if (kDebugMode) {
      debugPrint('[AUTH-TRACE][AUTH-DATA] repo_logout_start | callBackend=$callBackend');
    }
    if (callBackend) {
      try {
        await _remoteDataSource.logout();
        if (kDebugMode) {
          debugPrint('[AUTH-TRACE][AUTH-DATA] repo_logout_backend_success | ok=true');
        }
      } catch (e) {
        if (kDebugMode) {
          debugPrint('[AUTH-TRACE][AUTH-DATA] repo_logout_backend_error | ignored=true, errorType=${e.runtimeType}');
        }
        // Best-effort backend logout: always continue wiping local session
        // even if the device is offline or the server returns an error.
      }
    }

    await _sessionManager.clearSession(
      isExpired: !callBackend,
      notify: true,
    );
    if (kDebugMode) {
      debugPrint('[AUTH-TRACE][AUTH-DATA] repo_logout_complete | isExpired=${!callBackend}');
    }
  }
}