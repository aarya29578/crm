import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

/// Synchronous callback that returns the active campaign identifier
/// (e.g., comma-separated campaign IDs from `HomeController.selectedCampaignId`),
/// or `null` when no campaign filter is active.
///
/// Keeps `lib/core/network` decoupled from GetX and `HomeController`.
typedef CampaignProvider = String? Function();

/// Dio interceptor that attaches the active CRM campaign query parameter
/// (`?campaign=...`) to non-auth business requests.
///
/// Extends plain [Interceptor] (not [QueuedInterceptor]) because reading
/// the active campaign in memory is synchronous and requires no queueing.
class CampaignInterceptor extends Interceptor {
  /// Optional `RequestOptions.extra` key to explicitly opt a request in or out:
  /// `Options(extra: {CampaignInterceptor.includeCampaignKey: false})`
  static const String includeCampaignKey = 'includeCampaign';

  /// Default query parameter key expected by the CRM backend (`?campaign=...`).
  static const String defaultQueryParamKey = 'campaign';

  /// Path segments that must never receive an automatic `?campaign=` filter:
  /// - `/auth/`: Authentication endpoints are not campaign-scoped.
  /// - `/campaign/all`: Matches legacy `dio_util.dart:45` so the campaign
  ///   picker itself is never filtered by the currently selected campaign.
  static const List<String> _excludedPathSegments = <String>[
    '/auth/',
    '/campaign/all',
  ];

  final CampaignProvider _campaignProvider;
  final String _queryParamKey;

  CampaignInterceptor({
    required CampaignProvider campaignProvider,
    String queryParamKey = defaultQueryParamKey,
  })  : _campaignProvider = campaignProvider,
        _queryParamKey = queryParamKey;

  @override
  void onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) {
    bool attached = false;
    bool skipped = false;
    try {
      if (_shouldAttachCampaign(options)) {
        final String? campaign = _campaignProvider()?.trim();

        if (campaign != null && campaign.isNotEmpty) {
          // Copy into a new mutable map so `const` queryParameters never crash.
          options.queryParameters = <String, dynamic>{
            ...options.queryParameters,
            _queryParamKey: campaign,
          };
          attached = true;
        }
      } else {
        skipped = true;
      }
    } catch (_) {
      // Matches legacy `dio_util.dart:37-55`: never allow a campaign lookup
      // error to block or reject an outgoing API request.
    }

    if (kDebugMode) {
      debugPrint(
        '[AUTH-TRACE][NET] campaign_onRequest | path=${options.path}, campaignAttached=$attached, skipped=$skipped',
      );
    }

    handler.next(options);
  }

  /// Determines whether [options] should receive the campaign query parameter.
  bool _shouldAttachCampaign(RequestOptions options) {
    // 1. Respect an explicit per-request override in `options.extra`.
    final Object? explicitFlag = options.extra[includeCampaignKey];
    if (explicitFlag is bool) {
      return explicitFlag;
    }

    // 2. Skip excluded paths (`/auth/*` and `/campaign/all`).
    final String normalizedPath =
        options.path.split('?').first.trim().toLowerCase();
    final bool isExcluded = _excludedPathSegments.any(
      (String segment) => normalizedPath.contains(segment),
    );
    if (isExcluded) {
      return false;
    }

    // 3. Never overwrite a campaign parameter already provided by the caller
    //    (either in `queryParameters` or hardcoded inside the URL string).
    final bool alreadyProvided =
        options.queryParameters.containsKey(_queryParamKey) ||
            options.uri.queryParameters.containsKey(_queryParamKey);
    if (alreadyProvided) {
      return false;
    }

    return true;
  }
}