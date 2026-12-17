import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_sixvalley_ecommerce/data/model/api_response.dart';
import 'package:flutter_sixvalley_ecommerce/features/auth/controllers/auth_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/auth/domain/services/auth_service_interface.dart';
import 'package:flutter_sixvalley_ecommerce/main.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeAuthService extends Fake implements AuthServiceInterface {
  ApiResponseModel? registerWithOtpResult;
  final List<String> savedTokens = [];

  @override
  Future<dynamic> registerWithOtp(String name,
      {String? email, required String phone}) async {
    return registerWithOtpResult;
  }

  @override
  Future<void> saveUserToken(String token) async {
    savedTokens.add(token);
  }
}

void main() {
  testWidgets('registerWithOtp error snackbar shows the server message', (tester) async {
    final service = _FakeAuthService()
      ..registerWithOtpResult = ApiResponseModel.withSuccess(Response(
        requestOptions: RequestOptions(path: '/registration-with-otp'),
        statusCode: 422,
        data: {
          'errors': [
            {'code': 'otp', 'message': 'OTP registration rejected'}
          ]
        },
      ));
    final controller = AuthController(authServiceInterface: service);
    addTearDown(controller.dispose);

    await tester.pumpWidget(MaterialApp(
      navigatorKey: navigatorKey,
      home: const Scaffold(body: SizedBox()),
    ));

    final response = await controller.registerWithOtp(
      'New Customer',
      email: 'new@example.com',
      phone: '+201012345678',
    );
    await tester.pump();

    expect(response.isSuccess, isFalse);
    expect(response.message, 'OTP registration rejected');
    expect(controller.loginErrorMessage, 'OTP registration rejected');
    expect(controller.isPhoneNumberVerificationButtonLoading, isFalse);
    expect(find.text('OTP registration rejected'), findsOneWidget);
    expect(service.savedTokens, isEmpty);

    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
  });
}
