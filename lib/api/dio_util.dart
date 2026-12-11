import 'package:dio/dio.dart';

import 'package:crm_flutter/core/network/dio_client.dart';

// WHAT: Strangler-Fig bridge exposing our hardened DioClient to legacy DioApi callers.
// WHY: Legacy DioUtil.init() has 0 callers and previously imported retired LoginPage.
// WHAT breaks: Never call DioUtil.dio before InitialBinding runs DioUtil.attachClient().
class DioUtil {
  static late Dio dio;

  static void attachClient(DioClient client) {
    dio = client.dio;
  }
}