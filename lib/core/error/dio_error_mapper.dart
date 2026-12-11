import 'dart:io';

import 'package:crm_flutter/core/error/api_exception.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

/// Pure translator that converts raw [DioException] (and any unknown error)
/// into our standardized [ApiException].
///
/// Keeps all HTTP status-code branching and backend JSON error parsing in one
/// single place instead of duplicating it across repositories and controllers.
class DioErrorMapper {
  // Private constructor: all methods are stateless static helpers.
  DioErrorMapper._();

  /// Universal entry point for any `catch (e)` block in repositories.
  ///
  /// - If [error] is already an [ApiException], returns it unchanged.
  /// - If [error] is a [DioException], maps it via [fromDioException].
  /// - Otherwise wraps it as an [ApiErrorType.unknown] exception.
  static ApiException fromObject(Object error) {
    if (error is ApiException) {
      return error;
    }
    if (error is DioException) {
      return fromDioException(error);
    }
    return ApiException(
      message: 'Something went wrong. Please try again.',
      type: ApiErrorType.unknown,
      originalError: error,
    );
  }

  /// Translates a [DioException] into a clean, user-friendly [ApiException].
  static ApiException fromDioException(DioException error) {
    final ApiException mapped = _mapDioException(error);
    if (kDebugMode) {
      debugPrint(
        '[AUTH-TRACE][ERROR] dio_error_mapped | dioType=${error.type}, statusCode=${mapped.statusCode}, apiType=${mapped.type}, message=${mapped.message}',
      );
    }
    return mapped;
  }

  static ApiException _mapDioException(DioException error) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout :
        return ApiException(
          message:
              'Connection timed out. Please check your internet and try again.',
          type: ApiErrorType.timeout,
          originalError: error,
        );

      case DioExceptionType.connectionError:
        return ApiException(
          message:
              'No internet connection. Please check your network and try again.',
          type: ApiErrorType.network,
          originalError: error,
        );

      case DioExceptionType.badCertificate:
        return ApiException(
          message: 'Secure connection failed. Please try again later.',
          type: ApiErrorType.network,
          originalError: error,
        );

      case DioExceptionType.cancel:
        return ApiException(
          message: 'Request was cancelled.',
          type: ApiErrorType.cancelled,
          originalError: error,
        );

      case DioExceptionType.badResponse:
        return _fromBadResponse(error);

      case DioExceptionType.unknown:
        // On some Android/iOS networks, offline failures arrive as `unknown`
        // wrapping a `SocketException`.
        if (error.error is SocketException) {
          return ApiException(
            message:
                'No internet connection. Please check your network and try again.',
            type: ApiErrorType.network,
            originalError: error,
          );
        }
        return ApiException(
          message: 'An unexpected network error occurred. Please try again.',
          type: ApiErrorType.unknown,
          originalError: error,
        );
    }
  }

  /// Maps HTTP 4xx and 5xx responses using status code + backend JSON message.
  static ApiException _fromBadResponse(DioException error) {
    final int? statusCode = error.response?.statusCode;
    final String? serverMessage = _extractServerMessage(error.response?.data);

    switch (statusCode) {
      case 400:
      case 422:
        return ApiException(
          message:
              serverMessage ?? 'Invalid request. Please check your details.',
          type: ApiErrorType.badRequest,
          statusCode: statusCode,
          originalError: error,
        );

      case 401:
        return ApiException(
          message:
              serverMessage ?? 'Your session has expired. Please sign in again.',
          type: ApiErrorType.unauthorized,
          statusCode: statusCode,
          originalError: error,
        );

      case 403:
        return ApiException(
          message:
              serverMessage ?? 'You do not have permission to perform this action.',
          type: ApiErrorType.forbidden,
          statusCode: statusCode,
          originalError: error,
        );

      case 404:
        return ApiException(
          message: serverMessage ?? 'Requested resource was not found.',
          type: ApiErrorType.notFound,
          statusCode: statusCode,
          originalError: error,
        );

      default:
        if (statusCode != null && statusCode >= 500) {
          final String? friendlyDuplicateMessage =
              _mapDuplicateKeyMessage(serverMessage);
          if (friendlyDuplicateMessage != null) {
            return ApiException(
              message: friendlyDuplicateMessage,
              type: ApiErrorType.badRequest,
              statusCode: statusCode,
              originalError: error,
            );
          }

          return ApiException(
            message: serverMessage ?? 'Server error. Please try again later.',
            type: ApiErrorType.server,
            statusCode: statusCode,
            originalError: error,
          );
        }

        return ApiException(
          message: serverMessage ?? 'Request failed. Please try again.',
          type: ApiErrorType.unknown,
          statusCode: statusCode,
          originalError: error,
        );
    }
  }

  /// Safely extracts a human-readable message from backend error JSON.
  ///
  /// Checks the keys observed across the CRM backend (`message`, `detail`,
  /// `error`) and ignores blank strings or raw HTML error pages.
  static String? _extractServerMessage(dynamic data) {
    if (data is Map) {
      const List<String> candidateKeys = <String>['message', 'detail', 'error'];
      for (final String key in candidateKeys) {
        final dynamic value = data[key];
        if (value is String && value.trim().isNotEmpty) {
          return value.trim();
        }
      }
    } else if (data is String && data.trim().isNotEmpty) {
      // Ignore raw HTML error pages (e.g., Nginx 502 Bad Gateway HTML).
      final String trimmed = data.trim();
      if (!trimmed.startsWith('<')) {
        return trimmed;
      }
    }
    return null;
  }

  /// Translates raw MongoDB `E11000` duplicate-key strings into safe UI copy
  /// so database collection/index internals are never shown to end users.
  static String? _mapDuplicateKeyMessage(String? message) {
    if (message == null) return null;
    final String lower = message.toLowerCase();
    if (!lower.contains('e11000') && !lower.contains('duplicate key')) {
      return null;
    }
    if (lower.contains('email')) {
      return 'An account with this email already exists.';
    }
    return 'This record already exists.';
  }
  
}