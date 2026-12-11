import 'package:flutter/foundation.dart';

class AppConfig {
  // Private constructor: prevents writing `AppConfig()`.
  AppConfig._();

  // Reads API_BASE_URL from `--dart-define` if provided.
  // Otherwise defaults safely to the HTTPS production server.
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://api.silgatecrm.com/api/v1',
  );

  // Standard network timeouts (used by Dio).
  static const Duration connectTimeout = Duration(seconds: 15);
  static const Duration receiveTimeout = Duration(seconds: 20);
  static const Duration sendTimeout = Duration(seconds: 15);

  // Controls visibility of mobile Sign-Up on LoginPage.
  // Keep `true` while testing Sign-Up; flip to `false` before release.
  static const bool enableMobileSignUp = false;

  // Safety check: blocks Release builds from ever using unencrypted http://.
  static void validateConfig() {
    if (kReleaseMode && !baseUrl.startsWith('https://')) {
      throw StateError(
        'Release builds must use an HTTPS API_BASE_URL. Found: $baseUrl',
      );
    }
  }
}
