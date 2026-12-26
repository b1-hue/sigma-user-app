import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_sixvalley_ecommerce/data/datasource/remote/dio/dio_client.dart';
import 'package:flutter_sixvalley_ecommerce/data/datasource/remote/dio/logging_interceptor.dart';
import 'package:flutter_sixvalley_ecommerce/data/model/api_response.dart';
import 'package:flutter_sixvalley_ecommerce/di_container.dart' as di;
import 'package:flutter_sixvalley_ecommerce/features/auth/controllers/auth_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/auth/domain/services/auth_service_interface.dart';
import 'package:flutter_sixvalley_ecommerce/features/auth/screens/checkout_registration_screen.dart';
import 'package:flutter_sixvalley_ecommerce/features/auth/screens/customer_password_recovery_screen.dart';
import 'package:flutter_sixvalley_ecommerce/features/cart/controllers/cart_controller.dart';
import 'package:flutter_sixvalley_ecommerce/main.dart';

class _ScriptedAdapter implements HttpClientAdapter {
  final Future<ResponseBody> Function(RequestOptions options) handler;
  final List<RequestOptions> requests = [];

  _ScriptedAdapter(this.handler);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    requests.add(options);
    return handler(options);
  }

  @override
  void close({bool force = false}) {}
}

class _FakeAuthService extends Fake implements AuthServiceInterface {
  String? savedToken;

  @override
  Future<void> saveUserToken(String token) async {
    savedToken = token;
  }
}

class _FakeAuthController extends Fake
    with ChangeNotifier
    implements AuthController {
  final _FakeAuthService service = _FakeAuthService();
  String? guestToken = 'guest-77';
  int clearSharedDataCalls = 0;
  final List<bool> passwordChangeRequiredValues = [];

  @override
  AuthServiceInterface get authServiceInterface => service;

  @override
  String? getGuestToken() => guestToken;

  @override
  Future<bool> clearSharedData() async {
    clearSharedDataCalls++;
    return true;
  }

  @override
  void setPasswordChangeRequired(bool value) {
    passwordChangeRequiredValues.add(value);
  }
}

class _FakeCartController extends Fake
    with ChangeNotifier
    implements CartController {
  bool mergeResult = true;
  int mergeCalls = 0;
  int getCartDataCalls = 0;

  @override
  Future<bool> mergeGuestCart() async {
    mergeCalls++;
    return mergeResult;
  }

  @override
  Future<ApiResponseModel> getCartData(BuildContext context,
      {bool reload = true}) async {
    getCartDataCalls++;
    return ApiResponseModel.withSuccess(Response(
      requestOptions: RequestOptions(path: '/cart'),
      statusCode: 200,
      data: const [],
    ));
  }
}

ResponseBody _jsonResponse(Object data, {int statusCode = 200}) {
  return ResponseBody.fromString(
    jsonEncode(data),
    statusCode,
    headers: {
      Headers.contentTypeHeader: ['application/json'],
    },
  );
}

Future<void> _registerDio(_ScriptedAdapter adapter) async {
  SharedPreferences.setMockInitialValues({});
  FlutterSecureStorage.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  di.sl.registerSingleton<DioClient>(
    DioClient(
      'https://example.test',
      Dio()..httpClientAdapter = adapter,
      loggingInterceptor: LoggingInterceptor(),
      sharedPreferences: prefs,
    ),
  );
}

Future<void> _fillAndSubmitCheckoutForm(
  WidgetTester tester, {
  bool settle = true,
}) async {
  final fields = find.byType(TextFormField);
  await tester.enterText(fields.at(0), 'عميل جديد');
  await tester.enterText(fields.at(1), '01012345678');
  await tester.enterText(fields.at(2), 'secret123');
  await tester.tap(find.byType(Checkbox));
  await tester.pump();
  final button = find.byType(FilledButton);
  await tester.ensureVisible(button);
  await tester.tap(button);
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  tearDown(() async {
    await di.sl.reset();
  });

  group('CheckoutRegistrationScreen', () {
    testWidgets(
        'loads policies, submits registration payload, merges cart, and pops true',
        (tester) async {
      final adapter = _ScriptedAdapter((options) async {
        if (options.path.endsWith('/registration-policies')) {
          return _jsonResponse({
            'policies': [
              {'id': 11, 'title': 'Terms', 'content': 'Body', 'version': '1'},
              {'id': 22, 'title': 'Privacy', 'content': 'Body', 'version': '2'},
            ],
          });
        }
        return _jsonResponse({'token': 'new-user-token'});
      });
      await _registerDio(adapter);
      final auth = _FakeAuthController();
      final cart = _FakeCartController();
      addTearDown(auth.dispose);
      addTearDown(cart.dispose);

      bool? poppedResult;
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<AuthController>.value(value: auth),
            ChangeNotifierProvider<CartController>.value(value: cart),
          ],
          child: MaterialApp(
            home: Builder(
              builder: (context) => Scaffold(
                body: ElevatedButton(
                  onPressed: () async {
                    poppedResult = await Navigator.of(context).push<bool>(
                      MaterialPageRoute(
                        builder: (_) => const CheckoutRegistrationScreen(),
                      ),
                    );
                  },
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      await _fillAndSubmitCheckoutForm(tester);

      final postReq = adapter.requests
          .singleWhere((r) => r.path.endsWith('/checkout-register'));
      expect(postReq.data, {
        'name': 'عميل جديد',
        'phone': '01012345678',
        'password': 'secret123',
        'terms_accepted': true,
        'policy_version_ids': [11, 22],
        'guest_id': 'guest-77',
      });
      expect(auth.service.savedToken, 'new-user-token');
      expect(cart.mergeCalls, 1);
      expect(cart.getCartDataCalls, 1);
      expect(poppedResult, isTrue);
    });

    testWidgets('shows cart merge error and locks form when mergeGuestCart fails',
        (tester) async {
      final adapter = _ScriptedAdapter((options) async {
        if (options.path.endsWith('/registration-policies')) {
          return _jsonResponse({'policies': []});
        }
        return _jsonResponse({'token': 'tok-merge-fail'});
      });
      await _registerDio(adapter);
      final auth = _FakeAuthController();
      final cart = _FakeCartController()..mergeResult = false;
      addTearDown(auth.dispose);
      addTearDown(cart.dispose);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<AuthController>.value(value: auth),
            ChangeNotifierProvider<CartController>.value(value: cart),
          ],
          child: const MaterialApp(home: CheckoutRegistrationScreen()),
        ),
      );
      await tester.pumpAndSettle();

      await _fillAndSubmitCheckoutForm(tester, settle: false);

      expect(
        find.text(
            'تم إنشاء حسابك، لكن تعذر تحديث السلة. ارجع إلى السلة وأعد المحاولة؛ المنتجات محفوظة.'),
        findsOneWidget,
      );
      expect(cart.getCartDataCalls, 0);
      final button = tester.widget<FilledButton>(find.byType(FilledButton));
      expect(button.onPressed, isNull);
    });

    testWidgets('maps 422, 500, and connection errors to exact Arabic messages',
        (tester) async {
      int registerMode = 422;
      final adapter = _ScriptedAdapter((options) async {
        if (options.path.endsWith('/registration-policies')) {
          return _jsonResponse({'policies': []});
        }
        if (registerMode == 0) {
          throw DioException(
            requestOptions: options,
            type: DioExceptionType.connectionError,
          );
        }
        return _jsonResponse({'message': 'err'}, statusCode: registerMode);
      });
      await _registerDio(adapter);
      final auth = _FakeAuthController();
      final cart = _FakeCartController();
      addTearDown(auth.dispose);
      addTearDown(cart.dispose);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<AuthController>.value(value: auth),
            ChangeNotifierProvider<CartController>.value(value: cart),
          ],
          child: const MaterialApp(home: CheckoutRegistrationScreen()),
        ),
      );
      await tester.pumpAndSettle();

      await _fillAndSubmitCheckoutForm(tester);
      expect(
        find.text(
            'تعذّر إنشاء الحساب. راجع بياناتك، أو سجّل الدخول إن كان لديك حساب.'),
        findsOneWidget,
      );

      registerMode = 500;
      await tester.tap(find.byType(FilledButton));
      await tester.pumpAndSettle();
      expect(find.text('حدث خطأ غير متوقع. حاول مرة أخرى.'), findsOneWidget);

      registerMode = 0;
      await tester.tap(find.byType(FilledButton));
      await tester.pumpAndSettle();
      expect(
        find.text('تعذّر الاتصال. تأكد من الإنترنت وحاول مرة أخرى.'),
        findsOneWidget,
      );
    });

    testWidgets('shows error when policy fetch fails', (tester) async {
      final adapter = _ScriptedAdapter((options) async {
        return _jsonResponse({'error': 'fail'}, statusCode: 500);
      });
      await _registerDio(adapter);
      final auth = _FakeAuthController();
      final cart = _FakeCartController();
      addTearDown(auth.dispose);
      addTearDown(cart.dispose);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<AuthController>.value(value: auth),
            ChangeNotifierProvider<CartController>.value(value: cart),
          ],
          child: const MaterialApp(home: CheckoutRegistrationScreen()),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(
        find.text('تعذر تحميل السياسات. أعد فتح الصفحة بعد التحقق من الاتصال.'),
        findsOneWidget,
      );
    });
  });

  group('CustomerPasswordRecoveryScreen', () {
    testWidgets(
        'changeRequired posts password change, clears session, and navigates to login',
        (tester) async {
      final adapter = _ScriptedAdapter((options) async {
        return _jsonResponse({'message': 'changed'});
      });
      await _registerDio(adapter);
      final auth = _FakeAuthController();
      addTearDown(auth.dispose);

      final router = GoRouter(
        navigatorKey: navigatorKey,
        initialLocation: '/recovery',
        routes: [
          GoRoute(
            path: '/recovery',
            builder: (_, __) =>
                const CustomerPasswordRecoveryScreen(changeRequired: true),
          ),
          GoRoute(
            path: '/login',
            builder: (_, __) => const Scaffold(body: Text('LOGIN_ROUTE')),
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ChangeNotifierProvider<AuthController>.value(
          value: auth,
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'temp-pass');
      await tester.enterText(fields.at(1), 'newpass123');
      await tester.enterText(fields.at(2), 'newpass123');

      final saveBtn = find.text('حفظ كلمة المرور الجديدة');
      await tester.ensureVisible(saveBtn);
      await tester.tap(saveBtn);
      await tester.pumpAndSettle();

      expect(adapter.requests, hasLength(1));
      expect(adapter.requests.first.path,
          '/api/v1/customer/password-recovery/change');
      expect(adapter.requests.first.data, {
        'current_password': 'temp-pass',
        'password': 'newpass123',
        'password_confirmation': 'newpass123',
      });
      expect(auth.clearSharedDataCalls, 1);
      expect(auth.passwordChangeRequiredValues, [false]);
      expect(find.text('LOGIN_ROUTE'), findsOneWidget);
    });

    testWidgets('changeRequired displays Arabic error message on failure',
        (tester) async {
      final adapter = _ScriptedAdapter((options) async {
        return _jsonResponse({'message': 'invalid'}, statusCode: 422);
      });
      await _registerDio(adapter);
      final auth = _FakeAuthController();
      addTearDown(auth.dispose);

      await tester.pumpWidget(
        ChangeNotifierProvider<AuthController>.value(
          value: auth,
          child: const MaterialApp(
            home: CustomerPasswordRecoveryScreen(changeRequired: true),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'wrong-temp');
      await tester.enterText(fields.at(1), 'newpass123');
      await tester.enterText(fields.at(2), 'newpass123');
      await tester.tap(find.text('حفظ كلمة المرور الجديدة'));
      await tester.pumpAndSettle();

      expect(
        find.text(
            'تعذر تغيير الكلمة. تحقق من الكلمة المؤقتة وصلاحيتها وكلمة المرور الجديدة.'),
        findsOneWidget,
      );
      expect(auth.clearSharedDataCalls, 0);
    });

    testWidgets(
        'recovery request includes optional email and shows error message on failure',
        (tester) async {
      bool failRequest = false;
      final adapter = _ScriptedAdapter((options) async {
        if (options.path.endsWith('/conversation')) {
          return _jsonResponse({'messages': []}, statusCode: 404);
        }
        if (failRequest) {
          return _jsonResponse({'message': 'server error'}, statusCode: 500);
        }
        return _jsonResponse({'message': 'تم استلام طلبك بنجاح'});
      });
      await _registerDio(adapter);

      await tester.pumpWidget(
        const MaterialApp(home: CustomerPasswordRecoveryScreen()),
      );
      await tester.pumpAndSettle();

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'أحمد علي');
      await tester.enterText(fields.at(1), '01098765432');
      await tester.enterText(fields.at(2), 'ahmed@example.com');

      final submitBtn = find.text('تواصل مع الدعم');
      await tester.ensureVisible(submitBtn);
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      final req = adapter.requests
          .singleWhere((r) => r.path.endsWith('/password-recovery/request'));
      expect(req.data, {
        'name': 'أحمد علي',
        'phone': '01098765432',
        'email': 'ahmed@example.com',
      });
      expect(find.text('تم استلام طلبك بنجاح'), findsOneWidget);

      failRequest = true;
      await tester.ensureVisible(submitBtn);
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();
      expect(
        find.text('تعذر إرسال الطلب. تحقق من الاتصال وأعد المحاولة.'),
        findsOneWidget,
      );
      await tester.pumpWidget(const SizedBox());
    });
  });
}
