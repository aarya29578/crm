import 'package:shared_preferences/shared_preferences.dart';

class LocalStorage {
  // [AUTH-ISSUE][CRITICAL] Plain-Text Token Storage: Static `SharedPreferences` wrapper stores unencrypted 7-day JWTs instead of `flutter_secure_storage` (Android Keystore / iOS Keychain).
  static SharedPreferences? sharedPreferences;
}
