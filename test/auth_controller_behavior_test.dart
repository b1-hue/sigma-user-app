import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_sixvalley_ecommerce/data/model/api_response.dart';
import 'package:flutter_sixvalley_ecommerce/features/auth/controllers/auth_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/auth/domain/models/register_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/auth/domain/models/social_login_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/auth/domain/services/auth_service_interface.dart';
import 'package:flutter_sixvalley_ecommerce/features/auth/enums/from_page.dart';
import 'package:flutter_sixvalley_ecommerce/features/splash/controllers/splash_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/splash/domain/models/config_model.dart';
import 'package:flutter_sixvalley_ecommerce/localization/controllers/localization_controller.dart';
import 'package:flutter_sixvalley_ecommerce/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

class _FakeSplash extends Fake with ChangeNotifier implements SplashController {
  _FakeSplash(this._config);
  final ConfigModel _config;
  @override
  ConfigModel? get configModel => _config;
  @override
  CurrencyList? get myCurrency =>
      CurrencyList(symbol: 'EGP', exchangeRate: 1.0, code: 'EGP');
  @override
  CurrencyList? get usdCurrency =>
      CurrencyList(symbol: 'USD', exchangeRate: 1.0, code: 'USD');
}

class _FakeLocalization extends Fake
    with ChangeNotifier
    implements LocalizationController {
  _FakeLocalization(this.language);
  final String language;
  @override
  String? getCurrentLanguage() => language;
  @override
  bool get isLtr => true;
}

class _FakeAuthService extends Fake implements AuthServiceInterface {
  ApiResponseModel? loginResult;
  Completer<ApiResponseModel>? loginCompleter;
  int loginCalls = 0;
  String? lastUserInput;
  String? lastPassword;
  String? lastType;

  Map<String, dynamic>? lastSocialBody;
  ApiResponseModel? socialLoginResult;
  Completer<ApiResponseModel>? socialCompleter;

  Map<String, dynamic>? lastRegisterBody;
  ApiResponseModel? registrationResult;
  Completer<ApiResponseModel>? registrationCompleter;
  Object? registrationThrow;

  final List<String> savedTokens = [];
  int deviceUpdates = 0;
  final List<String> languageCalls = [];
  final List<String> checkEmailCalls = [];
  ApiResponseModel? checkEmailResult;
  final List<String> checkPhoneCalls = [];
  ApiResponseModel? checkPhoneResult;
  Map<String, dynamic>? lastFirebaseArgs;
  ApiResponseModel? firebaseVerifyResult;
  final List<String> savedUserLogs = [];
  int clearCredentialsCalls = 0;

  ApiResponseModel _ok(Object? data) => ApiResponseModel.withSuccess(Response(
        requestOptions: RequestOptions(path: '/test'),
        statusCode: 200,
        data: data,
      ));

  @override
  Future<dynamic> login(String? userInput, String? password, String? type) {
    loginCalls++;
    lastUserInput = userInput;
    lastPassword = password;
    lastType = type;
    if (loginCompleter != null) return loginCompleter!.future;
    return Future.value(loginResult);
  }

  @override
  Future<dynamic> socialLogin(Map<String, dynamic> body) {
    lastSocialBody = Map<String, dynamic>.from(body);
    if (socialCompleter != null) return socialCompleter!.future;
    return Future.value(socialLoginResult);
  }

  @override
  Future<dynamic> registration(Map<String, dynamic> body) {
    lastRegisterBody = Map<String, dynamic>.from(body);
    if (registrationThrow != null) return Future.error(registrationThrow!);
    if (registrationCompleter != null) return registrationCompleter!.future;
    return Future.value(registrationResult);
  }

  @override
  Future<void> saveUserToken(String token) async {
    savedTokens.add(token);
  }

  @override
  Future<dynamic> updateDeviceToken() async {
    deviceUpdates++;
    return _ok(const {});
  }

  @override
  Future<dynamic> setLanguageCode(String token) {
    languageCalls.add(token);
    return Future.value(_ok(const {}));
  }

  @override
  Future<dynamic> checkEmail(String checkMail) {
    checkEmailCalls.add(checkMail);
    return Future.value(checkEmailResult ?? _ok(const {'token': 'email-token'}));
  }

  @override
  Future<dynamic> checkPhone(String checkPhone) {
    checkPhoneCalls.add(checkPhone);
    return Future.value(checkPhoneResult ?? _ok(const {'token': 'phone-token'}));
  }

  @override
  Future<dynamic> firebaseAuthVerify({
    required String phoneNumber,
    required String session,
    required String otp,
    required bool isForgetPassword,
  }) {
    lastFirebaseArgs = {
      'phoneNumber': phoneNumber,
      'session': session,
      'otp': otp,
      'isForgetPassword': isForgetPassword,
    };
    return Future.value(firebaseVerifyResult);
  }

  @override
  Future<void> saveUserEmailAndPassword(String userData) async {
    savedUserLogs.add(userData);
  }

  @override
  Future<bool> clearUserEmailAndPassword() async {
    clearCredentialsCalls++;
    return true;
  }
}

class _CallbackRecorder {
  List<dynamic>? args;
  void call(dynamic a, dynamic b, dynamic c, dynamic d, dynamic e, dynamic f,
      dynamic g, dynamic h, dynamic i, dynamic j, dynamic k) {
    args = [a, b, c, d, e, f, g, h, i, j, k];
  }
}

ConfigModel _config({int status = 0, int phone = 0, int email = 0, int firebase = 0}) {
  return ConfigModel(
    currencyModel: 'single_currency',
    currencySymbolPosition: 'right',
    decimalPointSettings: 2,
    customerVerification: CustomerVerification(
      status: status,
      phone: phone,
      email: email,
      firebase: firebase,
    ),
  );
}

ApiResponseModel _okResponse(Object? data, {int statusCode = 200}) {
  return ApiResponseModel.withSuccess(Response(
    requestOptions: RequestOptions(path: '/test'),
    statusCode: statusCode,
    data: data,
  ));
}

Widget _providers({
  required AuthController auth,
  required ConfigModel config,
  required Widget child,
  String language = 'en',
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<SplashController>.value(value: _FakeSplash(config)),
      ChangeNotifierProvider<LocalizationController>.value(
          value: _FakeLocalization(language)),
      ChangeNotifierProvider<AuthController>.value(value: auth),
    ],
    child: child,
  );
}

Widget _materialApp({required Widget home, String locale = 'en'}) {
  return MaterialApp(
    navigatorKey: navigatorKey,
    locale: Locale(locale),
    supportedLocales: const [Locale('en'), Locale('ar')],
    localizationsDelegates: const [
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    home: home,
  );
}

Future<void> _pumpPlain(
  WidgetTester tester, {
  required AuthController auth,
  required ConfigModel config,
  String locale = 'en',
  String language = 'en',
}) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pumpWidget(_providers(
    auth: auth,
    config: config,
    language: language,
    child: _materialApp(home: const Scaffold(body: SizedBox()), locale: locale),
  ));
}

GoRouter _router() {
  return GoRouter(
    navigatorKey: navigatorKey,
    initialLocation: '/',
    routes: [
      GoRoute(path: '/', builder: (_, __) => const Scaffold(body: Text('ROOT'))),
      GoRoute(
        path: '/:page',
        builder: (_, state) => Scaffold(
          body: Text('ROUTE:${state.uri.path}?${state.uri.query}'),
        ),
      ),
    ],
  );
}

Future<GoRouter> _pumpRouter(
  WidgetTester tester, {
  required AuthController auth,
  required ConfigModel config,
}) async {
  final router = _router();
  addTearDown(router.dispose);
  await tester.pumpWidget(const SizedBox());
  await tester.pumpWidget(_providers(
    auth: auth,
    config: config,
    child: MaterialApp.router(
      routerConfig: router,
      locale: const Locale('en'),
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
    ),
  ));
  return router;
}

Future<void> _dismissSnackBar(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 3));
  await tester.pumpAndSettle();
}

void main() {
  group('login', () {
    testWidgets('stores token, flags account state and skips device token for password change',
        (tester) async {
      final service = _FakeAuthService()
        ..loginResult = _okResponse({
          'token': 'tok-a',
          'must_change_password': true,
          'account_suspended': true,
        });
      final controller = AuthController(authServiceInterface: service);
      addTearDown(controller.dispose);
      await _pumpPlain(tester, auth: controller, config: _config());
      var notifications = 0;
      controller.addListener(() => notifications++);

      final response = await controller.login(
          'user@example.com', 'secret', 'email', FromPage.login,
          toNavigateScreen: '/target', onLoginSuccess: () {});

      expect(service.loginCalls, 1);
      expect(service.lastUserInput, 'user@example.com');
      expect(service.lastPassword, 'secret');
      expect(service.lastType, 'email');
      expect(service.savedTokens, ['tok-a']);
      expect(service.deviceUpdates, 0);
      expect(controller.mustChangePassword, isTrue);
      expect(controller.accountSuspended, isTrue);
      expect(controller.isLoading, isFalse);
      expect(controller.loginErrorMessage, '');
      expect(response.isSuccess, isTrue);
      expect(response.message, 'verification');
      expect(notifications, greaterThanOrEqualTo(3));

      final service2 = _FakeAuthService()
        ..loginResult = _okResponse({'token': 'tok-b'});
      final controller2 = AuthController(authServiceInterface: service2);
      addTearDown(controller2.dispose);
      await _pumpPlain(tester, auth: controller2, config: _config());

      final response2 = await controller2.login(
          'u', 'p', 'phone', FromPage.login);

      expect(service2.loginCalls, 1);
      expect(service2.savedTokens, ['tok-b']);
      expect(service2.deviceUpdates, 1);
      expect(controller2.mustChangePassword, isFalse);
      expect(controller2.accountSuspended, isFalse);
      expect(controller2.isLoading, isFalse);
      expect(response2.isSuccess, isTrue);
    });

    testWidgets('switches verification channel to the configured unverified identity',
        (tester) async {
      final cases = <({
        ConfigModel config,
        Map<String, dynamic> data,
        List<String> email,
        List<String> phone,
      })>[
        (
          config: _config(status: 1, phone: 0, email: 1),
          data: {
            'temporary_token': 'tmp',
            'email': 'e@example.com',
            'phone': '+2010',
            'is_phone_verified': true,
            'is_email_verified': false,
          },
          email: ['e@example.com'],
          phone: [],
        ),
        (
          config: _config(status: 1, phone: 1, email: 0),
          data: {
            'temporary_token': 'tmp',
            'email': 'e@example.com',
            'phone': '+2010',
            'is_phone_verified': false,
            'is_email_verified': true,
          },
          email: [],
          phone: ['+2010'],
        ),
        (
          config: _config(status: 1, phone: 0, email: 1),
          data: {
            'temporary_token': 'tmp',
            'email': 'e@example.com',
            'is_phone_verified': false,
            'is_email_verified': false,
          },
          email: ['e@example.com'],
          phone: [],
        ),
        (
          config: _config(status: 1, phone: 1, email: 0),
          data: {
            'temporary_token': 'tmp',
            'phone': '+2010',
            'is_phone_verified': false,
            'is_email_verified': false,
          },
          email: [],
          phone: ['+2010'],
        ),
      ];

      for (final entry in cases) {
        final service = _FakeAuthService()..loginResult = _okResponse(entry.data);
        final controller = AuthController(authServiceInterface: service);
        addTearDown(controller.dispose);
        await _pumpPlain(tester, auth: controller, config: entry.config);

        final response = await controller.login(
            'typed-input', 'secret', 'phone', FromPage.verification);

        expect(service.savedTokens, isEmpty);
        expect(service.checkEmailCalls, entry.email);
        expect(service.checkPhoneCalls, entry.phone);
        expect(response.isSuccess, isFalse);
        expect(response.message, 'verification');
        expect(controller.isLoading, isFalse);
      }
    });

    testWidgets('temporary token without active verification does nothing',
        (tester) async {
      final service = _FakeAuthService()
        ..loginResult = _okResponse({
          'temporary_token': 'tmp',
          'email': 'e@example.com',
          'is_phone_verified': true,
          'is_email_verified': false,
        });
      final controller = AuthController(authServiceInterface: service);
      addTearDown(controller.dispose);
      await _pumpPlain(
          tester, auth: controller, config: _config(status: 0, phone: 0, email: 1));

      await controller.login('u', 'p', 'email', FromPage.verification);

      expect(service.checkEmailCalls, isEmpty);
      expect(service.checkPhoneCalls, isEmpty);
      expect(service.savedTokens, isEmpty);
      expect(controller.resendButtonLoading, isFalse);
      expect(controller.isLoading, isFalse);
    });

    testWidgets('exposes loading while pending then shows server error',
        (tester) async {
      final completer = Completer<ApiResponseModel>();
      final service = _FakeAuthService()..loginCompleter = completer;
      final controller = AuthController(authServiceInterface: service);
      addTearDown(controller.dispose);
      await _pumpPlain(tester, auth: controller, config: _config());

      final future = controller.login('u', 'p', 'email', FromPage.login);
      await tester.pump();
      expect(controller.isLoading, isTrue);

      completer.complete(ApiResponseModel.withError('Invalid credentials'));
      final response = await future;
      await tester.pump();

      expect(response.isSuccess, isFalse);
      expect(response.message, 'Invalid credentials');
      expect(controller.isLoading, isFalse);
      expect(find.text('Invalid credentials'), findsOneWidget);
      await _dismissSnackBar(tester);
    });

    testWidgets('missing token or malformed verification flag does not save a session',
        (tester) async {
      final service = _FakeAuthService()..loginResult = _okResponse(const {});
      final controller = AuthController(authServiceInterface: service);
      addTearDown(controller.dispose);
      await _pumpPlain(tester, auth: controller, config: _config());

      final response = await controller.login('u', 'p', 'email', FromPage.login);
      expect(response.isSuccess, isFalse);
      expect(response.message, 'verification');
      expect(service.savedTokens, isEmpty);
      expect(service.deviceUpdates, 0);
      expect(controller.isLoading, isFalse);

      final service2 = _FakeAuthService()
        ..loginResult = _okResponse({
          'token': 'tok-ignored',
          'is_phone_verified': 'not-a-bool',
        });
      final controller2 = AuthController(authServiceInterface: service2);
      addTearDown(controller2.dispose);
      await _pumpPlain(tester, auth: controller2, config: _config());

      final response2 = await controller2.login('u', 'p', 'email', FromPage.login);
      expect(response2.isSuccess, isFalse);
      expect(service2.savedTokens, isEmpty);
      expect(controller2.isLoading, isFalse);
    });
  });

  group('socialLogin', () {
    testWidgets('token success saves session, syncs language and forwards callback',
        (tester) async {
      final service = _FakeAuthService()
        ..socialLoginResult = _okResponse({
          'token': 'soc-tok',
          'user': {'phone': '+2010', 'is_phone_verified': true},
        });
      final controller = AuthController(authServiceInterface: service);
      addTearDown(controller.dispose);
      await _pumpPlain(tester, auth: controller, config: _config());
      var notifications = 0;
      controller.addListener(() => notifications++);
      final model = SocialLoginModel(
        token: 'fb-token',
        uniqueId: 'uid',
        medium: 'facebook',
        email: 'fb@example.com',
      )..name = 'FB Name';
      final recorder = _CallbackRecorder();
      void onSuccess() {}

      await controller.socialLogin(model, recorder.call, 'from-page', onSuccess);

      expect(service.lastSocialBody, model.toJson());
      expect(service.savedTokens, ['soc-tok']);
      expect(service.deviceUpdates, 1);
      expect(service.languageCalls, ['en']);
      expect(recorder.args, [
        true,
        'soc-tok',
        null,
        null,
        null,
        'facebook',
        null,
        'fb@example.com',
        'FB Name',
        'from-page',
        onSuccess,
      ]);
      expect(controller.isLoading, isFalse);
      expect(notifications, greaterThanOrEqualTo(2));
    });

    testWidgets('temporary token branch skips session storage', (tester) async {
      final service = _FakeAuthService()
        ..socialLoginResult = _okResponse({
          'temp_token': 'tmp',
          'user': {'phone': '+2010', 'is_phone_verified': false},
        });
      final controller = AuthController(authServiceInterface: service);
      addTearDown(controller.dispose);
      await _pumpPlain(tester, auth: controller, config: _config());
      final model = SocialLoginModel(medium: 'google', email: 'g@example.com');
      final recorder = _CallbackRecorder();
      void onSuccess() {}

      await controller.socialLogin(model, recorder.call, 'from', onSuccess);

      expect(service.savedTokens, isEmpty);
      expect(service.deviceUpdates, 0);
      expect(service.languageCalls, isEmpty);
      expect(recorder.args, [
        true,
        null,
        'tmp',
        null,
        null,
        'google',
        null,
        'g@example.com',
        null,
        'from',
        onSuccess,
      ]);
      expect(controller.isLoading, isFalse);
    });

    testWidgets('unverified phone forwards phone for phone or firebase verification',
        (tester) async {
      for (final config in [
        _config(phone: 1, email: 0, firebase: 0),
        _config(phone: 0, email: 0, firebase: 1),
      ]) {
        final service = _FakeAuthService()
          ..socialLoginResult = _okResponse({
            'user': {'phone': '+2010', 'is_phone_verified': 0},
          });
        final controller = AuthController(authServiceInterface: service);
        addTearDown(controller.dispose);
        await _pumpPlain(tester, auth: controller, config: config);
        final model = SocialLoginModel(medium: 'facebook', email: 'f@example.com');
        final recorder = _CallbackRecorder();
        void onSuccess() {}

        await controller.socialLogin(model, recorder.call, 'from', onSuccess);

        expect(service.savedTokens, isEmpty);
        expect(recorder.args![0], isTrue);
        expect(recorder.args![1], isNull);
        expect(recorder.args![2], isNull);
        expect(recorder.args![6], '+2010');
        expect(recorder.args![10], onSuccess);
      }
    });

    testWidgets('integer-one verified flag falls through to invalid credentials snackbar',
        (tester) async {
      final service = _FakeAuthService()
        ..socialLoginResult = _okResponse({
          'user': {'phone': '+2010', 'is_phone_verified': 1},
        });
      final controller = AuthController(authServiceInterface: service);
      addTearDown(controller.dispose);
      await _pumpPlain(tester, auth: controller, config: _config(phone: 1));
      final recorder = _CallbackRecorder();

      await controller.socialLogin(
          SocialLoginModel(medium: 'facebook'), recorder.call, 'from', null);
      await tester.pump();

      expect(recorder.args, isNull);
      expect(find.text('Invalid login credentials'), findsOneWidget);
      expect(controller.isLoading, isFalse);
      await _dismissSnackBar(tester);
    });

    testWidgets('invalid credentials uses Arabic wording', (tester) async {
      final service = _FakeAuthService()
        ..socialLoginResult = _okResponse(const {'user': null});
      final controller = AuthController(authServiceInterface: service);
      addTearDown(controller.dispose);
      await _pumpPlain(tester, auth: controller, config: _config(), locale: 'ar');
      final recorder = _CallbackRecorder();

      await controller.socialLogin(
          SocialLoginModel(medium: 'facebook'), recorder.call, 'from', null);
      await tester.pump();

      expect(find.text('بيانات تسجيل الدخول غير صحيحة'), findsOneWidget);
      await _dismissSnackBar(tester);
    });

    testWidgets('non-200 response goes through ApiChecker and clears loading',
        (tester) async {
      final service = _FakeAuthService()
        ..socialLoginResult = ApiResponseModel.withError('social boom');
      final controller = AuthController(authServiceInterface: service);
      addTearDown(controller.dispose);
      await _pumpPlain(tester, auth: controller, config: _config());
      final recorder = _CallbackRecorder();

      await controller.socialLogin(
          SocialLoginModel(medium: 'facebook'), recorder.call, 'from', null);
      await tester.pump();

      expect(recorder.args, isNull);
      expect(controller.isLoading, isFalse);
      expect(find.text('social boom'), findsOneWidget);
      await _dismissSnackBar(tester);
    });
  });

  group('registration', () {
    testWidgets('token success saves session, updates device and navigates home',
        (tester) async {
      final service = _FakeAuthService()
        ..registrationResult = _okResponse({'token': 'reg-tok'});
      final controller = AuthController(authServiceInterface: service);
      addTearDown(controller.dispose);
      await _pumpRouter(tester, auth: controller, config: _config());
      final register = RegisterModel(
        email: 'new@example.com',
        password: 'secret',
        fName: 'First',
        lName: 'Last',
        termsAccepted: 1,
        privacyAccepted: 1,
        policyVersionIds: const [1, 2],
      )..phone = '+201012345678';

      await controller.registration(register, () {}, _config(), '/from', () {});
      await tester.pumpAndSettle();

      expect(service.lastRegisterBody, register.toJson());
      expect(service.savedTokens, ['reg-tok']);
      expect(service.deviceUpdates, 1);
      expect(controller.isLoading, isFalse);
      expect(find.textContaining('ROUTE:/dashboard'), findsOneWidget);
      expect(find.textContaining('page=home'), findsOneWidget);
    });

    testWidgets('temporary token routes to verification using the configured channel',
        (tester) async {
      final emailService = _FakeAuthService()
        ..registrationResult = _okResponse({'temporary_token': 'temp-reg'});
      final emailController = AuthController(authServiceInterface: emailService);
      addTearDown(emailController.dispose);
      await _pumpRouter(
          tester,
          auth: emailController,
          config: _config(status: 1, phone: 0, email: 1, firebase: 0));
      final register = RegisterModel(
        email: 'new@example.com',
        password: 'secret',
      )..phone = '+201012345678';

      await emailController.registration(
          register, () {}, _config(status: 1, phone: 0, email: 1, firebase: 0), '/from', () {});
      await tester.pumpAndSettle();

      expect(emailService.checkEmailCalls, ['new@example.com']);
      expect(emailService.checkPhoneCalls, isEmpty);
      expect(emailService.savedTokens, isEmpty);
      expect(emailService.deviceUpdates, 0);
      expect(find.textContaining('ROUTE:/verification'), findsOneWidget);
      expect(find.textContaining('fromPage=login'), findsOneWidget);

      final phoneService = _FakeAuthService()
        ..registrationResult = _okResponse({'temporary_token': 'temp-reg'});
      final phoneController = AuthController(authServiceInterface: phoneService);
      addTearDown(phoneController.dispose);
      await _pumpRouter(
          tester,
          auth: phoneController,
          config: _config(status: 1, phone: 1, email: 0, firebase: 0));

      await phoneController.registration(
          register, () {}, _config(status: 1, phone: 1, email: 0, firebase: 0), '/from', () {});
      await tester.pumpAndSettle();

      expect(phoneService.checkPhoneCalls, ['+201012345678']);
      expect(phoneService.checkEmailCalls, isEmpty);
      expect(find.textContaining('ROUTE:/verification'), findsOneWidget);
    });

    testWidgets('temporary token with verification disabled does not check identity',
        (tester) async {
      final service = _FakeAuthService()
        ..registrationResult = _okResponse({'temporary_token': 'temp-reg'});
      final controller = AuthController(authServiceInterface: service);
      addTearDown(controller.dispose);
      await _pumpRouter(
          tester,
          auth: controller,
          config: _config(status: 0, phone: 1, email: 0, firebase: 0));
      final register = RegisterModel()..phone = '+201012345678';

      await controller.registration(
          register, () {}, _config(status: 0, phone: 1, email: 0, firebase: 0), '/from', () {});
      await tester.pumpAndSettle();

      expect(service.checkPhoneCalls, isEmpty);
      expect(service.checkEmailCalls, isEmpty);
      expect(service.savedTokens, isEmpty);
      expect(find.text('ROOT'), findsOneWidget);
    });

    testWidgets('service exception clears loading and shows error', (tester) async {
      final service = _FakeAuthService()..registrationThrow = Exception('network down');
      final controller = AuthController(authServiceInterface: service);
      addTearDown(controller.dispose);
      await _pumpPlain(tester, auth: controller, config: _config());
      final register = RegisterModel()..phone = '+201012345678';

      await controller.registration(register, () {}, _config(), '/from', () {});
      await tester.pump();

      expect(service.savedTokens, isEmpty);
      expect(service.deviceUpdates, 0);
      expect(controller.isLoading, isFalse);
      expect(find.textContaining('network down'), findsOneWidget);
      await _dismissSnackBar(tester);
    });
  });

  group('firebaseOtpLogin', () {
    testWidgets('token success stores session, remembers phone and navigates home',
        (tester) async {
      final service = _FakeAuthService()
        ..firebaseVerifyResult = _okResponse({'token': 'fb-tok'});
      final controller = AuthController(authServiceInterface: service);
      addTearDown(controller.dispose);
      await _pumpRouter(tester, auth: controller, config: _config());
      controller.toggleRememberMe();

      await controller.firebaseOtpLogin(
        phoneNumber: '+201012345678',
        session: 'sess-1',
        otp: '123456',
      );
      await tester.pumpAndSettle();

      expect(service.lastFirebaseArgs, {
        'phoneNumber': '+201012345678',
        'session': 'sess-1',
        'otp': '123456',
        'isForgetPassword': false,
      });
      expect(service.savedTokens, ['fb-tok']);
      expect(service.deviceUpdates, 1);
      expect(service.savedUserLogs, hasLength(1));
      expect(jsonDecode(service.savedUserLogs.single), {
        'country_code': '+20',
        'phone_number': '1012345678',
        'password': null,
        'email': null,
      });
      expect(controller.isActiveRememberMe, isFalse);
      expect(controller.isPhoneNumberVerificationButtonLoading, isFalse);
      expect(find.textContaining('ROUTE:/dashboard'), findsOneWidget);
    });

    testWidgets('temporary token pushes OTP registration route with target',
        (tester) async {
      final service = _FakeAuthService()
        ..firebaseVerifyResult = _okResponse({'temp_token': 'fb-temp'});
      final controller = AuthController(authServiceInterface: service);
      addTearDown(controller.dispose);
      await _pumpRouter(tester, auth: controller, config: _config());
      void onSuccess() {}

      await controller.firebaseOtpLogin(
        phoneNumber: '+201012345678',
        session: 'sess-2',
        otp: '654321',
        toNavigateScreen: '/after',
        onLoginSuccess: onSuccess,
      );
      await tester.pumpAndSettle();

      expect(service.savedTokens, isEmpty);
      expect(service.deviceUpdates, 0);
      expect(service.savedUserLogs, isEmpty);
      expect(find.textContaining('ROUTE:/otp-registration'), findsOneWidget);
      expect(find.textContaining('tempToken=fb-temp'), findsOneWidget);
      expect(find.textContaining('toNavigateScreen=/after'), findsOneWidget);
      expect(controller.isPhoneNumberVerificationButtonLoading, isFalse);
    });

    testWidgets('forget password pushes reset route without storing credentials',
        (tester) async {
      final service = _FakeAuthService()
        ..firebaseVerifyResult = _okResponse({'temp_token': 'ignored'});
      final controller = AuthController(authServiceInterface: service);
      addTearDown(controller.dispose);
      await _pumpRouter(tester, auth: controller, config: _config());
      controller.toggleRememberMe();

      await controller.firebaseOtpLogin(
        phoneNumber: '+201012345678',
        session: 'sess-3',
        otp: '123456',
        isForgetPassword: true,
      );
      await tester.pumpAndSettle();

      expect(service.savedTokens, isEmpty);
      expect(service.deviceUpdates, 0);
      expect(service.savedUserLogs, isEmpty);
      expect(find.textContaining('ROUTE:/reset-password'), findsOneWidget);
      expect(find.textContaining('mobileNumber=%2B201012345678'), findsOneWidget);
      expect(find.textContaining('otp=123456'), findsOneWidget);
      expect(controller.isPhoneNumberVerificationButtonLoading, isFalse);
    });

    testWidgets('error response shows firebase formatted message and clears loading',
        (tester) async {
      final service = _FakeAuthService()
        ..firebaseVerifyResult = ApiResponseModel(
          Response(
            requestOptions: RequestOptions(path: '/verify'),
            statusCode: 422,
            data: {'message': 'invalid_otp'},
          ),
          'invalid_otp',
          false,
        );
      final controller = AuthController(authServiceInterface: service);
      addTearDown(controller.dispose);
      await _pumpPlain(tester, auth: controller, config: _config());

      await controller.firebaseOtpLogin(
        phoneNumber: '+201012345678',
        session: 'sess-4',
        otp: '000000',
      );
      await tester.pump();

      expect(controller.isPhoneNumberVerificationButtonLoading, isFalse);
      expect(service.savedTokens, isEmpty);
      expect(find.text('invalid otp'), findsOneWidget);
      await _dismissSnackBar(tester);
    });
  });
}
