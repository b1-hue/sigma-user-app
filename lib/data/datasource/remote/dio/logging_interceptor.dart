import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_sixvalley_ecommerce/main.dart';
import 'package:flutter_sixvalley_ecommerce/features/auth/controllers/auth_controller.dart';
import 'package:flutter_sixvalley_ecommerce/helper/route_healper.dart';
import 'package:provider/provider.dart';

class LoggingInterceptor extends InterceptorsWrapper {
  int maxCharactersPerLine = 200;

  @override
  Future onRequest(
      RequestOptions options, RequestInterceptorHandler handler) async {
    return super.onRequest(options, handler);
  }

  @override
  Future onResponse(
      Response response, ResponseInterceptorHandler handler) async {
    if (kDebugMode) {
      debugPrint('<-- ${response.statusCode} ${response.requestOptions.method} HTTP');
    }
    return super.onResponse(response, handler);
  }

  @override
  Future onError(DioException err, ErrorInterceptorHandler handler) async {
    if (err.response?.data is Map &&
        err.response?.data['code'] == 'password_change_required' &&
        Get.context != null) {
      final auth = Get.context!.read<AuthController>();
      auth.setPasswordChangeRequired(true);
      RouterHelper.goRoutes.refresh();
    }
    if (kDebugMode) {
      debugPrint('ERROR[${err.response?.statusCode}] ${err.requestOptions.method} ${err.type.name}');
    }
    return super.onError(err, handler);
  }
}
