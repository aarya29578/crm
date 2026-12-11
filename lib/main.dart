import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:crm_flutter/common_widgets/notificationService.dart';
import 'package:crm_flutter/core/bindings/initial_binding.dart';
import 'package:crm_flutter/core/config/app_config.dart';
import 'package:crm_flutter/core/routes/app_pages.dart';
import 'package:crm_flutter/helper/call_helper.dart';
import 'package:crm_flutter/local_storage/local_storage.dart';
import 'package:crm_flutter/services/incoming_call_service.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Safety check: blocks Release builds from using unencrypted http://
  AppConfig.validateConfig();

  // Initialize SharedPreferences FIRST before any service or binding reads it.
  final SharedPreferences prefs = await SharedPreferences.getInstance();
  LocalStorage.sharedPreferences = prefs;
  if (kDebugMode) {
    debugPrint(
      '[AUTH-TRACE][BOOT] config_and_prefs_ready | baseUrl=${AppConfig.baseUrl}, prefsReady=true',
    );
  }

  CallHelper.initialize();

  await NotificationService.init();
  await NotificationService.requestPermission();

  IncomingCallService.initialize();

  await SystemChrome.setPreferredOrientations(<DeviceOrientation>[
    DeviceOrientation.portraitUp,
  ]);

  runApp(MyApp(prefs: prefs));
}

class MyApp extends StatelessWidget {
  final SharedPreferences prefs;

  const MyApp({super.key, required this.prefs});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      navigatorKey: navigatorKey,
      initialBinding: InitialBinding(prefs: prefs),
      initialRoute: AppPages.initial,
      getPages: AppPages.routes,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        appBarTheme: const AppBarTheme(backgroundColor: Colors.blue),
      ),
      debugShowCheckedModeBanner: false,
    );
  }
}