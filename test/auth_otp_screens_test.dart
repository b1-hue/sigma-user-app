import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:pin_code_fields/pin_code_fields.dart';
import 'package:provider/provider.dart';
import 'package:flutter_sixvalley_ecommerce/data/model/api_response.dart';
import 'package:flutter_sixvalley_ecommerce/data/model/response_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/auth/controllers/auth_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/auth/domain/models/signup_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/auth/domain/models/user_log_data.dart';
import 'package:flutter_sixvalley_ecommerce/features/auth/enums/from_page.dart';
import 'package:flutter_sixvalley_ecommerce/features/auth/screens/otp_login_screen.dart';
import 'package:flutter_sixvalley_ecommerce/features/auth/screens/otp_registration_screen.dart';
import 'package:flutter_sixvalley_ecommerce/features/auth/screens/otp_verification_screen.dart';
import 'package:flutter_sixvalley_ecommerce/features/auth/widgets/social_login_widget.dart';
import 'package:flutter_sixvalley_ecommerce/features/order_details/controllers/order_details_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/splash/controllers/splash_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/splash/domain/models/business_pages_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/splash/domain/models/config_model.dart';
import 'package:flutter_sixvalley_ecommerce/localization/app_localization.dart';
import 'package:flutter_sixvalley_ecommerce/localization/controllers/localization_controller.dart';
import 'package:flutter_sixvalley_ecommerce/main.dart';
import 'package:flutter_sixvalley_ecommerce/theme/controllers/theme_controller.dart';

class _TestLabels extends AppLocalization {
  _TestLabels(super.locale)
      : _values = jsonDecode(
          File('assets/language/${locale.languageCode}.json').readAsStringSync(),
        ) as Map<String, dynamic>;

  final Map<String, dynamic> _values;

  @override
  String? translate(String? key) => _values[key]?.toString() ?? key;
}

class _TestLabelsDelegate extends LocalizationsDelegate<AppLocalization> {
  const _TestLabelsDelegate();

  @override
  bool isSupported(Locale locale) => true;

  @override
  Future<AppLocalization> load(Locale locale) =>
      SynchronousFuture(_TestLabels(locale));

  @override
  bool shouldReload(covariant LocalizationsDelegate<AppLocalization> old) =>
      false;
}

class _FakeThemeController extends Fake
    with ChangeNotifier
    implements ThemeController {
  @override
  bool get darkTheme => false;
}

class _FakeLocalizationController extends Fake
    with ChangeNotifier
    implements LocalizationController {
  @override
  bool get isLtr => true;
}

class _FakeSplashController extends Fake
    with ChangeNotifier
    implements SplashController {
  _FakeSplashController(this._configModel);

  final ConfigModel _configModel;

  @override
  ConfigModel? get configModel => _configModel;

  @override
  List<BusinessPageModel>? get defaultBusinessPages => const [];
}

class _FakeOrderDetailsController extends Fake
    with ChangeNotifier
    implements OrderDetailsController {
  int statusCodeToReturn = 200;
  final List<({int orderId, String otp})> digitalVerifyCalls = [];

  @override
  Future<ApiResponseModel> verifyDigitalProductOtp({
    required int orderId,
    required String otp,
  }) async {
    digitalVerifyCalls.add((orderId: orderId, otp: otp));
    return ApiResponseModel.withSuccess(Response(
      requestOptions: RequestOptions(path: '/digital-otp'),
      statusCode: statusCodeToReturn,
      data: const {'message': 'ok'},
    ));
  }
}

class _FakeAuthController extends Fake
    with ChangeNotifier
    implements AuthController {
  bool _isAcceptTerms = false;
  bool _isActiveRememberMe = false;
  final bool _isLoading = false;
  bool _isPhoneVerificationLoading = false;
  final bool _resendLoading = false;
  String _verificationCode = '';
  bool _isEnableVerificationCode = false;
  final String _verificationID = 'vid-99';

  final List<String> calls = [];
  UserLogData? lastSavedUserLog;
  SignUpModel? lastSentVerificationSignUp;
  String? lastSentVerificationType;
  FromPage? lastSentVerificationFromPage;
  bool? lastSentVerificationIsResend;
  Map<String, dynamic>? lastFirebaseOtpArgs;
  int navigateToHomeCalls = 0;
  int clearSavedCredentialsCalls = 0;

  ResponseModel registerWithOtpResponse = ResponseModel('ok', true);
  (ResponseModel, String?) registerWithSocialResponse =
      (ResponseModel('ok', true), null);
  ResponseModel verifyPhoneResponse = ResponseModel('ok', true);
  ResponseModel verifyEmailResponse = ResponseModel('ok', true);
  (ResponseModel?, String?) verifyPhoneForOtpResponse =
      (ResponseModel('ok', true), null);
  ResponseModel verifyProfileInfoResponse = ResponseModel('ok', true);
  ResponseModel verifyTokenResponse = ResponseModel('ok', true);
  ResponseModel? forgetPasswordResponse = ResponseModel('resent', true);

  @override
  bool get isAcceptTerms => _isAcceptTerms;
  set isAcceptTerms(bool value) {
    _isAcceptTerms = value;
    notifyListeners();
  }

  @override
  bool get isActiveRememberMe => _isActiveRememberMe;
  set isActiveRememberMe(bool value) {
    _isActiveRememberMe = value;
    notifyListeners();
  }

  @override
  bool get isLoading => _isLoading;

  @override
  bool get isPhoneNumberVerificationButtonLoading => _isPhoneVerificationLoading;
  set isPhoneNumberVerificationButtonLoading(bool value) {
    _isPhoneVerificationLoading = value;
    notifyListeners();
  }

  @override
  bool get resendButtonLoading => _resendLoading;

  @override
  String get verificationCode => _verificationCode;

  @override
  bool get isEnableVerificationCode => _isEnableVerificationCode;

  @override
  String? get verificationID => _verificationID;

  @override
  void toggleTermsCheck() {
    _isAcceptTerms = !_isAcceptTerms;
    notifyListeners();
  }

  @override
  void toggleRememberMe() {
    _isActiveRememberMe = !_isActiveRememberMe;
    calls.add('toggleRememberMe');
    notifyListeners();
  }

  @override
  void updateVerificationCode(String query) {
    _verificationCode = query;
    _isEnableVerificationCode = query.length == 6;
    notifyListeners();
  }

  @override
  Future<void> firebaseVerifyPhoneNumber(
    String phoneNumber,
    FromPage fromPage, {
    bool isForgetPassword = false,
    bool isResend = false,
    String? toNavigateScreen,
    VoidCallback? onLoginSuccess,
  }) async {
    calls.add('firebaseVerifyPhoneNumber:$phoneNumber:$fromPage');
  }

  @override
  Future<ResponseModel> checkPhoneForOtp(
    String phone,
    FromPage fromPage, {
    String? toNavigateScreen,
    VoidCallback? onLoginSuccess,
  }) async {
    calls.add('checkPhoneForOtp:$phone:$fromPage');
    return ResponseModel('ok', true);
  }

  @override
  void removeGoogleLogIn() {
    calls.add('removeGoogleLogIn');
  }

  @override
  Future<void> getGuestIdUrl() async {
    calls.add('getGuestIdUrl');
  }

  @override
  Future<ResponseModel> registerWithOtp(
    String name, {
    String? email,
    required String phone,
  }) async {
    calls.add('registerWithOtp:$name:$email:$phone');
    return registerWithOtpResponse;
  }

  @override
  Future<(ResponseModel, String?)> registerWithSocialMedia(
    String name, {
    required String email,
    String? phone,
    String? socialToken,
  }) async {
    calls.add('registerWithSocialMedia:$name:$email:$phone:$socialToken');
    return registerWithSocialResponse;
  }

  @override
  void saveUserEmailAndPassword(UserLogData userLogData) {
    lastSavedUserLog = userLogData;
    calls.add('saveUserEmailAndPassword');
  }

  @override
  Future<bool> clearUserEmailAndPassword() async {
    clearSavedCredentialsCalls++;
    calls.add('clearUserEmailAndPassword');
    return true;
  }

  @override
  void navigateToHome(String? fromPage, VoidCallback? onLoginSuccess) {
    navigateToHomeCalls++;
    onLoginSuccess?.call();
    calls.add('navigateToHome:$fromPage');
  }

  @override
  Future<void> sendVerificationCode(
    ConfigModel config,
    SignUpModel signUpModel, {
    String? type,
    FromPage? fromPage,
    bool isResend = false,
    String? toNavigateScreen,
    VoidCallback? onLoginSuccess,
  }) async {
    lastSentVerificationSignUp = signUpModel;
    lastSentVerificationType = type;
    lastSentVerificationFromPage = fromPage;
    lastSentVerificationIsResend = isResend;
    calls.add('sendVerificationCode:$type:$fromPage:$isResend');
  }

  @override
  Future<void> firebaseOtpLogin({
    required String phoneNumber,
    required String session,
    required String otp,
    bool isForgetPassword = false,
    String? toNavigateScreen,
    VoidCallback? onLoginSuccess,
  }) async {
    lastFirebaseOtpArgs = {
      'phoneNumber': phoneNumber,
      'session': session,
      'otp': otp,
      'isForgetPassword': isForgetPassword,
    };
    calls.add('firebaseOtpLogin:$phoneNumber:$session:$otp:$isForgetPassword');
  }

  @override
  Future<ResponseModel> verifyPhone(String phone, String token) async {
    calls.add('verifyPhone:$phone');
    return verifyPhoneResponse;
  }

  @override
  Future<ResponseModel> verifyEmail(String email) async {
    calls.add('verifyEmail:$email');
    return verifyEmailResponse;
  }

  @override
  Future<(ResponseModel?, String?)> verifyPhoneForOtp(String phone) async {
    calls.add('verifyPhoneForOtp:$phone');
    return verifyPhoneForOtpResponse;
  }

  @override
  Future<ResponseModel> verifyProfileInfo(String userInput, String type) async {
    calls.add('verifyProfileInfo:$userInput:$type');
    return verifyProfileInfoResponse;
  }

  @override
  Future<ResponseModel> verifyToken(String email) async {
    calls.add('verifyToken:$email');
    return verifyTokenResponse;
  }

  @override
  Future<ResponseModel?> forgetPassword({
    required ConfigModel config,
    required String phoneOrEmail,
    required String type,
    bool isResend = false,
  }) async {
    calls.add('forgetPassword:$phoneOrEmail:$type:$isResend');
    return forgetPasswordResponse;
  }
}

ConfigModel _makeConfig({
  int firebase = 0,
  int status = 1,
  int phone = 1,
  int email = 1,
  int otpResendTime = 2,
  int socialLogin = 0,
  int manualLogin = 1,
  int google = 0,
}) {
  return ConfigModel(
    otpResendTime: otpResendTime,
    customerVerification: CustomerVerification(
      status: status,
      phone: phone,
      email: email,
      firebase: firebase,
    ),
    customerLogin: CustomerLogin(
      loginOption: LoginOption(
        manualLogin: manualLogin,
        otpLogin: 1,
        socialMediaLogin: socialLogin,
      ),
      socialMediaLoginOptions: SocialMediaLoginOptions(
        google: google,
        facebook: 0,
        apple: 0,
      ),
    ),
  );
}

Widget _wrapWithProviders({
  required Widget home,
  required _FakeAuthController auth,
  required ConfigModel config,
  _FakeOrderDetailsController? orderDetails,
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<AuthController>.value(value: auth),
      ChangeNotifierProvider<SplashController>.value(
        value: _FakeSplashController(config),
      ),
      ChangeNotifierProvider<LocalizationController>.value(
        value: _FakeLocalizationController(),
      ),
      ChangeNotifierProvider<ThemeController>.value(
        value: _FakeThemeController(),
      ),
      if (orderDetails != null)
        ChangeNotifierProvider<OrderDetailsController>.value(
          value: orderDetails,
        ),
    ],
    child: MaterialApp(
      navigatorKey: navigatorKey,
      locale: const Locale('en'),
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: const [
        _TestLabelsDelegate(),
        ...GlobalMaterialLocalizations.delegates,
      ],
      home: home,
    ),
  );
}

void main() {
  group('OtpLoginScreen', () {
    testWidgets('toggles remember-me, validates phone, and calls checkPhoneForOtp or firebase',
        (tester) async {
      final auth = _FakeAuthController();
      addTearDown(auth.dispose);

      await tester.pumpWidget(_wrapWithProviders(
        home: const OtpLoginScreen(),
        auth: auth,
        config: _makeConfig(firebase: 0),
      ));
      await tester.pumpAndSettle();

      expect(find.byType(SocialLoginWidget), findsNothing);

      // Remember me toggle
      await tester.tap(find.text('Remember Me?'));
      await tester.pump();
      expect(auth.isActiveRememberMe, isTrue);

      // Terms not accepted yet -> Get OTP button does nothing
      await tester.tap(find.text('Get OTP'));
      await tester.pump();
      expect(auth.calls, ['toggleRememberMe']);

      // Accept terms and tap Get OTP with empty phone -> warning snackbar
      await tester.tap(find.byType(Checkbox));
      await tester.pump();
      await tester.tap(find.text('Get OTP'));
      await tester.pump();
      expect(find.text('Enter phone Number'), findsOneWidget);

      // Enter phone and submit -> checkPhoneForOtp
      await tester.enterText(find.byType(TextFormField), '1012345678');
      await tester.tap(find.text('Get OTP'));
      await tester.pump();
      expect(
        auth.calls,
        contains('checkPhoneForOtp:+201012345678:FromPage.otpLogin'),
      );
    });

    testWidgets('uses firebaseVerifyPhoneNumber when firebase=1 and shows social login when configured',
        (tester) async {
      final auth = _FakeAuthController()..isAcceptTerms = true;
      addTearDown(auth.dispose);

      await tester.pumpWidget(_wrapWithProviders(
        home: const OtpLoginScreen(),
        auth: auth,
        config: _makeConfig(
          firebase: 1,
          socialLogin: 1,
          manualLogin: 0,
          google: 1,
        ),
      ));
      await tester.pumpAndSettle();

      expect(find.byType(SocialLoginWidget), findsOneWidget);

      await tester.enterText(find.byType(TextFormField), '1099988877');
      await tester.tap(find.text('Get OTP'));
      await tester.pump();
      expect(
        auth.calls,
        contains('firebaseVerifyPhoneNumber:+201099988877:FromPage.otpLogin'),
      );
    });
    testWidgets('disposes internal phone TextEditingController when unmounted',
        (tester) async {
      final auth = _FakeAuthController();
      addTearDown(auth.dispose);

      final createdControllers = <TextEditingController>{};
      final disposedControllers = <TextEditingController>{};
      void listener(ObjectEvent event) {
        if (event.object is TextEditingController) {
          final ctrl = event.object as TextEditingController;
          if (event is ObjectCreated) {
            createdControllers.add(ctrl);
          } else if (event is ObjectDisposed) {
            disposedControllers.add(ctrl);
          }
        }
      }

      FlutterMemoryAllocations.instance.addListener(listener);
      addTearDown(() => FlutterMemoryAllocations.instance.removeListener(listener));

      await tester.pumpWidget(_wrapWithProviders(
        home: const OtpLoginScreen(),
        auth: auth,
        config: _makeConfig(firebase: 0),
      ));
      await tester.pump();

      await tester.pumpWidget(const SizedBox());
      await tester.pump();

      expect(createdControllers, isNotEmpty);
      expect(disposedControllers.containsAll(createdControllers), isTrue);
    });
  });

  group('OtpRegistrationScreen', () {
    testWidgets('phone userInput hides phone field, validates inputs, and registers with OTP',
        (tester) async {
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final auth = _FakeAuthController()..isActiveRememberMe = true;
      addTearDown(auth.dispose);

      await tester.pumpWidget(_wrapWithProviders(
        home: const OtpRegistrationScreen(
          tempToken: 'tmp-1',
          userInput: '+201012345678',
          userName: 'Tariq',
        ),
        auth: auth,
        config: _makeConfig(),
      ));
      await tester.pumpAndSettle();

      // Only Name + Email fields rendered when userInput is a phone number.
      expect(find.byType(TextFormField), findsNWidgets(2));
      expect(find.text('Tariq'), findsOneWidget);

      // Terms unchecked -> blocked
      await tester.tap(find.text('Done'));
      await tester.pump();
      expect(auth.calls, isEmpty);

      // Accept terms, empty email -> blocked
      await tester.tap(find.byType(Checkbox));
      await tester.pump();
      await tester.tap(find.text('Done'));
      await tester.pump();
      expect(auth.calls, isEmpty);

      // Valid email -> calls registerWithOtp, saves remember-me data, navigates home
      await tester.enterText(find.byType(TextFormField).at(1), 'tariq@test.com');
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();

      expect(
        auth.calls,
        contains('registerWithOtp:Tariq:tariq@test.com:+201012345678'),
      );
      expect(auth.lastSavedUserLog?.countryCode, '+20');
      expect(auth.lastSavedUserLog?.phoneNumber, '1012345678');
      expect(auth.lastSavedUserLog?.email, 'tariq@test.com');
      expect(auth.navigateToHomeCalls, 1);
    });

    testWidgets('email userInput shows phone field, normalizes local phone, and handles social registration branches',
        (tester) async {
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final auth = _FakeAuthController()..isAcceptTerms = true;
      addTearDown(auth.dispose);

      await tester.pumpWidget(_wrapWithProviders(
        home: const OtpRegistrationScreen(
          tempToken: 'social-tok-5',
          userInput: 'sara@example.com',
        ),
        auth: auth,
        config: _makeConfig(),
      ));
      await tester.pumpAndSettle();

      expect(find.byType(TextFormField), findsNWidgets(3));
      expect(find.text('sara@example.com'), findsOneWidget);

      // Branch 1: success + tempToken == null -> saves credentials & navigates home
      await tester.enterText(find.byType(TextFormField).at(0), 'Sara');
      await tester.enterText(find.byType(TextFormField).at(2), '01055554444');
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();

      expect(
        auth.calls,
        contains(
          'registerWithSocialMedia:Sara:sara@example.com:+201055554444:social-tok-5',
        ),
      );
      expect(auth.lastSavedUserLog?.countryCode, '+20');
      expect(auth.lastSavedUserLog?.phoneNumber, '+201055554444');
      expect(auth.navigateToHomeCalls, 1);

      // Branch 2: success + tempToken != null -> triggers sendVerificationCode
      auth.registerWithSocialResponse =
          (ResponseModel('verify', true), 'verify-temp');
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();

      expect(auth.lastSentVerificationSignUp?.phone, '+201055554444');
      expect(auth.lastSentVerificationType, 'phone');
      expect(auth.lastSentVerificationFromPage, FromPage.login);
    });
  });

  group('VerificationScreen', () {
    testWidgets('FromPage.login verifies phone and navigates home, and handles resend after timer expires',
        (tester) async {
      final auth = _FakeAuthController();
      addTearDown(auth.dispose);

      await tester.pumpWidget(_wrapWithProviders(
        home: const VerificationScreen('+201012345678', FromPage.login),
        auth: auth,
        config: _makeConfig(firebase: 0, status: 1, phone: 1, otpResendTime: 1),
      ));
      await tester.pump();

      // Enter 6-digit OTP via PinCodeTextField
      final pinField = tester.widget<PinCodeTextField>(
        find.byType(PinCodeTextField),
      );
      pinField.onChanged?.call('123456');
      await tester.pump();

      await tester.tap(find.text('Verify'));
      await tester.pump();

      expect(auth.calls, contains('verifyPhone:+201012345678'));
      expect(auth.navigateToHomeCalls, 1);

      // Wait for 1-second countdown to expire -> resend button appears
      await tester.pump(const Duration(seconds: 2));
      expect(find.text(' Resend'), findsOneWidget);
      await tester.tap(find.text(' Resend'));
      await tester.pump();

      expect(auth.lastSentVerificationType, 'phone');
      expect(auth.lastSentVerificationFromPage, FromPage.verification);
      expect(auth.lastSentVerificationIsResend, isTrue);

      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('FromPage.otpLogin handles direct login with remember-me and tempToken routing',
        (tester) async {
      final auth = _FakeAuthController()..isActiveRememberMe = true;
      addTearDown(auth.dispose);

      String? pushedOtpTempToken;
      final router = GoRouter(
        navigatorKey: navigatorKey,
        initialLocation: '/verify',
        routes: [
          GoRoute(
            path: '/verify',
            builder: (_, __) => const VerificationScreen(
              '+201012345678',
              FromPage.otpLogin,
            ),
          ),
          GoRoute(
            path: '/otp-registration',
            builder: (_, state) {
              pushedOtpTempToken = state.uri.queryParameters['tempToken'];
              return const Scaffold(body: Text('OTP_REG_ROUTE'));
            },
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<AuthController>.value(value: auth),
            ChangeNotifierProvider<SplashController>.value(
              value: _FakeSplashController(_makeConfig(firebase: 0)),
            ),
            ChangeNotifierProvider<ThemeController>.value(
              value: _FakeThemeController(),
            ),
          ],
          child: MaterialApp.router(
            routerConfig: router,
            locale: const Locale('en'),
            supportedLocales: const [Locale('en'), Locale('ar')],
            localizationsDelegates: const [
              _TestLabelsDelegate(),
              ...GlobalMaterialLocalizations.delegates,
            ],
          ),
        ),
      );
      await tester.pump();

      auth.updateVerificationCode('654321');
      await tester.pump();

      // Success without tempToken -> saves UserLogData and navigates home
      await tester.tap(find.text('Verify'));
      await tester.pump();
      expect(auth.calls, contains('verifyPhoneForOtp:+201012345678'));
      expect(auth.lastSavedUserLog?.countryCode, '+20');
      expect(auth.lastSavedUserLog?.phoneNumber, '1012345678');
      expect(auth.navigateToHomeCalls, 1);

      // Success with tempToken -> pushes OTP registration route
      auth.verifyPhoneForOtpResponse =
          (ResponseModel('ok', true), 'new-temp-tok');
      await tester.tap(find.text('Verify'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(pushedOtpTempToken, 'new-temp-tok');
      expect(find.text('OTP_REG_ROUTE'), findsOneWidget);
    });

    testWidgets('FromPage.forgetPassword supports firebase and non-firebase branches + resend',
        (tester) async {
      final auth = _FakeAuthController()
        ..verifyTokenResponse = ResponseModel('Invalid OTP', false);
      addTearDown(auth.dispose);

      await tester.pumpWidget(_wrapWithProviders(
        home: const VerificationScreen(
          '+201012345678',
          FromPage.forgetPassword,
          session: 'sess-1',
        ),
        auth: auth,
        config: _makeConfig(firebase: 0, otpResendTime: 1),
      ));
      await tester.pump();

      auth.updateVerificationCode('111222');
      await tester.pump();
      await tester.tap(find.text('Verify'));
      await tester.pump();

      expect(auth.calls, contains('verifyToken:+201012345678'));
      expect(find.text('Invalid OTP'), findsOneWidget);

      ScaffoldMessenger.of(
        tester.element(find.byType(VerificationScreen)),
      ).clearSnackBars();
      await tester.pump(const Duration(seconds: 2));
      await tester.tap(find.text(' Resend'));
      await tester.pump();
      expect(auth.calls, contains('forgetPassword:+201012345678:phone:true'));

      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('fromDigitalProduct verifies digital product OTP and pops on 200',
        (tester) async {
      final auth = _FakeAuthController();
      final orderDetails = _FakeOrderDetailsController();
      addTearDown(auth.dispose);
      addTearDown(orderDetails.dispose);

      await tester.pumpWidget(_wrapWithProviders(
        home: Builder(
          builder: (context) => Scaffold(
            body: ElevatedButton(
              onPressed: () {
                Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => const VerificationScreen(
                    'buyer@test.com',
                    FromPage.login,
                    fromDigitalProduct: true,
                    orderId: 55,
                  ),
                ));
              },
              child: const Text('go'),
            ),
          ),
        ),
        auth: auth,
        config: _makeConfig(otpResendTime: 5),
        orderDetails: orderDetails,
      ));

      await tester.tap(find.text('go'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      auth.updateVerificationCode('999888');
      await tester.pump();
      await tester.tap(find.text('Verify'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(orderDetails.digitalVerifyCalls, [(orderId: 55, otp: '999888')]);
      expect(find.text('go'), findsOneWidget);
    });

    testWidgets('FromPage.login email & firebase, FromPage.otpLogin firebase, FromPage.profile, and FromPage.forgetPassword firebase branches',
        (tester) async {
      // 1. FromPage.login with email
      final auth1 = _FakeAuthController();
      addTearDown(auth1.dispose);
      await tester.pumpWidget(_wrapWithProviders(
        home: const VerificationScreen('doc@example.com', FromPage.login),
        auth: auth1,
        config: _makeConfig(firebase: 0, status: 1, email: 1, otpResendTime: 5),
      ));
      await tester.pump();
      auth1.updateVerificationCode('111111');
      await tester.pump();
      await tester.tap(find.text('Verify'));
      await tester.pump();
      expect(auth1.calls, contains('verifyEmail:doc@example.com'));
      expect(auth1.navigateToHomeCalls, 1);

      // 2. FromPage.login with firebase phone
      final auth2 = _FakeAuthController();
      addTearDown(auth2.dispose);
      await tester.pumpWidget(_wrapWithProviders(
        home: const VerificationScreen(
          '+201012345678',
          FromPage.login,
          session: 'fb-sess-1',
        ),
        auth: auth2,
        config: _makeConfig(firebase: 1, status: 1),
      ));
      await tester.pump();
      auth2.updateVerificationCode('222222');
      await tester.pump();
      await tester.tap(find.text('Verify'));
      await tester.pump();
      expect(
        auth2.calls,
        contains('firebaseOtpLogin:+201012345678:fb-sess-1:222222:false'),
      );

      // 3. FromPage.otpLogin with firebase
      final auth3 = _FakeAuthController();
      addTearDown(auth3.dispose);
      await tester.pumpWidget(_wrapWithProviders(
        home: const VerificationScreen('+201012345678', FromPage.otpLogin),
        auth: auth3,
        config: _makeConfig(firebase: 1, status: 1),
      ));
      await tester.pump();
      auth3.updateVerificationCode('333333');
      await tester.pump();
      await tester.tap(find.text('Verify'));
      await tester.pump();
      expect(
        auth3.calls,
        contains('firebaseOtpLogin:+201012345678:vid-99:333333:false'),
      );

      // 4. FromPage.profile (email)
      final auth4 = _FakeAuthController()
        ..verifyProfileInfoResponse = ResponseModel('fail', false);
      addTearDown(auth4.dispose);
      await tester.pumpWidget(_wrapWithProviders(
        home: const VerificationScreen('me@example.com', FromPage.profile),
        auth: auth4,
        config: _makeConfig(firebase: 0, status: 1),
      ));
      await tester.pump();
      auth4.updateVerificationCode('444444');
      await tester.pump();
      await tester.tap(find.text('Verify'));
      await tester.pump();
      expect(auth4.calls, contains('verifyProfileInfo:me@example.com:email'));

      // 5. FromPage.forgetPassword with firebase phone
      final auth5 = _FakeAuthController();
      addTearDown(auth5.dispose);
      await tester.pumpWidget(_wrapWithProviders(
        home: const VerificationScreen(
          '+201012345678',
          FromPage.forgetPassword,
          session: 'fp-sess',
        ),
        auth: auth5,
        config: _makeConfig(firebase: 1, status: 1),
      ));
      await tester.pump();
      auth5.updateVerificationCode('555555');
      await tester.pump();
      await tester.tap(find.text('Verify'));
      await tester.pump();
      expect(
        auth5.calls,
        contains('firebaseOtpLogin:+201012345678:fp-sess:555555:true'),
      );

      await tester.pumpWidget(const SizedBox());
    });
  });
}
