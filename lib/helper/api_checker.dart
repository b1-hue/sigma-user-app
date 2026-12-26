import 'package:flutter_sixvalley_ecommerce/data/model/api_response.dart';
import 'package:flutter_sixvalley_ecommerce/data/model/error_response.dart';
import 'package:flutter_sixvalley_ecommerce/localization/language_constrants.dart';
import 'package:flutter_sixvalley_ecommerce/main.dart';
import 'package:flutter_sixvalley_ecommerce/features/auth/controllers/auth_controller.dart';
import 'package:flutter_sixvalley_ecommerce/common/basewidget/show_custom_snakbar_widget.dart';
import 'package:provider/provider.dart';

class ApiChecker {
  static void checkApi(ApiResponseModel apiResponse, {bool firebaseResponse = false}) {
    final context = Get.context;
    if (context == null || !context.mounted) return;
    if (apiResponse.error == null || apiResponse.error == '') return;
    if (apiResponse.error == 'Failed to load data - status code: 401') {
      context.read<AuthController>().clearSharedData();
      return;
    }
    final status = apiResponse.response?.statusCode;
    final message = status == 500
        ? getTranslated('internal_server_error', context)
        : getError(apiResponse).errors!.first.message;
    showCustomSnackBarWidget(
        firebaseResponse ? message?.replaceAll('_', ' ') : message,
        context,
        snackBarType: SnackBarType.error);
  }

  static ErrorResponse getError(ApiResponseModel apiResponse) {
    final body = apiResponse.response?.data;
    final error = apiResponse.error;
    for (final source in [body, error]) {
      if (source is ErrorResponse && source.errors?.isNotEmpty == true) {
        return source;
      }
      if (source is Map<String, dynamic>) {
        final parsed = ErrorResponse.fromJson(source);
        if (parsed.errors!.isNotEmpty) return parsed;
      }
    }
    final message = error is String && error.trim().isNotEmpty
        ? error
        : 'Unexpected server response';
    return ErrorResponse(errors: [Errors(code: '', message: message)]);
  }
}
