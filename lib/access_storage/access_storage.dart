import 'package:flutter/material.dart';

class AccessStorageController {
  // [AUTH-ISSUE][MEDIUM] Dead NavigatorKey: Never attached to `GetMaterialApp` (which uses `main.dart`'s top-level `navigatorKey`), making `DioUtil` error popups permanently null/dead code.
  static GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
}
