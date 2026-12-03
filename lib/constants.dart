

import 'package:crm_flutter/core/config/app_config.dart';

//production ip
//String link = "https://api.silgatecrm.com/api/v1";

// Bridge for legacy DioApi endpoints so they keep working without errors.
String get link => AppConfig.baseUrl;