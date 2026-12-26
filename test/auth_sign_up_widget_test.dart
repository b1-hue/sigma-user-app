import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_sixvalley_ecommerce/common/basewidget/custom_button_widget.dart';
import 'package:flutter_sixvalley_ecommerce/data/model/api_response.dart';
import 'package:flutter_sixvalley_ecommerce/data/model/response_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/auth/controllers/auth_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/auth/domain/models/register_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/auth/widgets/sign_up_widget.dart';
import 'package:flutter_sixvalley_ecommerce/features/profile/controllers/profile_contrroller.dart';
import 'package:flutter_sixvalley_ecommerce/features/splash/controllers/splash_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/splash/domain/models/business_pages_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/splash/domain/models/config_model.dart';
import 'package:flutter_sixvalley_ecommerce/main.dart';
import 'package:provider/provider.dart';

class _FakeAuthController extends Fake
    with ChangeNotifier
    implements AuthController {
  bool acceptTerms = false;
  bool policiesLoaded = false;
  bool loading = false;
  List<Map<String, dynamic>> policies = [];
  String? countryCode;
  bool? countryCodeNotify;
  int loadPoliciesCalls = 0;
  int guestIdCalls = 0;
  int registrationCalls = 0;
  RegisterModel? lastRegister;
  Function? lastCallback;
  ConfigModel? lastConfig;
  String? lastFromPage;
  VoidCallback? lastOnLoginSuccess;
  ApiResponseModel emailOtpResult =
      ApiResponseModel.withSuccess(Response(requestOptions: RequestOptions(path: '/')));
  ResponseModel phoneOtpResult = ResponseModel('tok', true);
  final List<(String, String)> sendEmailOtpCalls = [];
  final List<(String, String)> sendPhoneOtpCalls = [];
  final List<String> updatedEmails = [];
  final List<String> updatedPhones = [];

  @override
  bool get isAcceptTerms => acceptTerms;

  @override
  bool get registrationPoliciesLoaded => policiesLoaded;

  @override
  bool get isLoading => loading;

  @override
  List<Map<String, dynamic>> get requiredRegistrationPolicies => policies;

  @override
  void setCountryCode(String countryCode, {bool notify = true}) {
    this.countryCode = countryCode;
    countryCodeNotify = notify;
  }

  @override
  Future<void> loadRegistrationPolicies() async {
    loadPoliciesCalls++;
  }

  @override
  void toggleTermsCheck() {
    acceptTerms = !acceptTerms;
    notifyListeners();
  }

  @override
  Future registration(RegisterModel register, Function callback,
      ConfigModel config, String? fromPage, VoidCallback? onLoginSuccess) async {
    registrationCalls++;
    lastRegister = register;
    lastCallback = callback;
    lastConfig = config;
    lastFromPage = fromPage;
    lastOnLoginSuccess = onLoginSuccess;
  }

  @override
  Future<void> getGuestIdUrl() async {
    guestIdCalls++;
  }

  @override
  Future<ApiResponseModel> sendOtpToEmail(String email, String temporaryToken,
      {bool resendOtp = false}) async {
    sendEmailOtpCalls.add((email, temporaryToken));
    return emailOtpResult;
  }

  @override
  Future<ResponseModel> sendOtpToPhone(String phone, String temporaryToken,
      {bool fromResend = false}) async {
    sendPhoneOtpCalls.add((phone, temporaryToken));
    return phoneOtpResult;
  }

  @override
  void updateEmail(String email) {
    updatedEmails.add(email);
  }

  @override
  void updatePhone(String phone) {
    updatedPhones.add(phone);
  }
}

class _FakeSplashController extends Fake
    with ChangeNotifier
    implements SplashController {
  _FakeSplashController(this.configModel);

  @override
  final ConfigModel? configModel;

  @override
  List<BusinessPageModel>? get defaultBusinessPages => const [];
}

class _FakeProfileController extends Fake
    with ChangeNotifier
    implements ProfileController {
  int getUserInfoCalls = 0;

  @override
  Future<String> getUserInfo(BuildContext context) async {
    getUserInfoCalls++;
    return '-1';
  }
}

void _phoneView(WidgetTester tester) {
  tester.view.physicalSize = const Size(800, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Widget _host({
  required _FakeAuthController auth,
  required _FakeSplashController splash,
  required _FakeProfileController profile,
  Widget? child,
  String? fromPage = 'cart',
  VoidCallback? onLoginSuccess,
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<AuthController>.value(value: auth),
      ChangeNotifierProvider<SplashController>.value(value: splash),
      ChangeNotifierProvider<ProfileController>.value(value: profile),
    ],
    child: MaterialApp(
      navigatorKey: navigatorKey,
      home: Scaffold(
        body: SingleChildScrollView(
          child: child ??
              SignUpWidget(
                fromLogout: false,
                fromPage: fromPage,
                onLoginSuccess: onLoginSuccess,
              ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('initializes country code and policies, gates submit on terms',
      (tester) async {
    _phoneView(tester);
    final auth = _FakeAuthController()
      ..policiesLoaded = true
      ..policies = [
        {'id': 11, 'title': 'Terms'},
        {'id': '22', 'title': 'Privacy'},
        {'id': 'invalid', 'title': 'Bad'},
        {'id': 0, 'title': 'Zero'},
      ];
    final splash = _FakeSplashController(ConfigModel(
        emailVerification: false, phoneVerification: false));
    final profile = _FakeProfileController();
    addTearDown(auth.dispose);
    addTearDown(splash.dispose);
    addTearDown(profile.dispose);
    bool loggedInSuccess = false;

    await tester.pumpWidget(_host(
      auth: auth,
      splash: splash,
      profile: profile,
      onLoginSuccess: () => loggedInSuccess = true,
    ));
    await tester.pump();

    expect(auth.countryCode, '+20');
    expect(auth.countryCodeNotify, isFalse);
    expect(auth.loadPoliciesCalls, 1);
    expect(tester.widget<CustomButton>(find.byType(CustomButton)).onTap, isNull);

    await tester.tap(find.byType(Checkbox));
    await tester.pump();
    expect(auth.isAcceptTerms, isTrue);
    expect(tester.widget<CustomButton>(find.byType(CustomButton)).onTap,
        isNotNull);

    final fields = find.byType(TextFormField);
    expect(fields, findsNWidgets(6));
    await tester.enterText(fields.at(0), '  أحمد ');
    await tester.enterText(fields.at(1), ' علي ');
    await tester.enterText(fields.at(2), ' ahmed@example.com ');
    await tester.enterText(fields.at(3), '01012345678');
    await tester.enterText(fields.at(4), '12345678');
    await tester.enterText(fields.at(5), '12345678');
    await tester.tap(find.text('sign_up'));
    await tester.pump();

    expect(auth.registrationCalls, 1);
    final register = auth.lastRegister!;
    expect(register.fName, 'أحمد');
    expect(register.lName, 'علي');
    expect(register.email, 'ahmed@example.com');
    expect(register.phone, '+201012345678');
    expect(register.password, '12345678');
    expect(register.termsAccepted, 1);
    expect(register.privacyAccepted, 1);
    expect(register.policyVersionIds, [11, 22]);
    expect(auth.lastConfig, same(splash.configModel));
    expect(auth.lastFromPage, 'cart');
    expect(auth.lastOnLoginSuccess, isNotNull);
    auth.lastOnLoginSuccess!();
    expect(loggedInSuccess, isTrue);
    expect(auth.lastCallback, isNotNull);
  });

  testWidgets('shows validation errors instead of registering invalid fields',
      (tester) async {
    _phoneView(tester);
    final auth = _FakeAuthController()
      ..policiesLoaded = true
      ..acceptTerms = true;
    final splash = _FakeSplashController(ConfigModel(
        emailVerification: false, phoneVerification: false));
    final profile = _FakeProfileController();
    addTearDown(auth.dispose);
    addTearDown(splash.dispose);
    addTearDown(profile.dispose);

    await tester.pumpWidget(
        _host(auth: auth, splash: splash, profile: profile));
    await tester.pump();

    await tester.tap(find.text('sign_up'));
    await tester.pump();

    expect(auth.registrationCalls, 0);
    expect(find.text('first_name_field_is_required'), findsOneWidget);
    expect(find.text('last_name_field_is_required'), findsOneWidget);
    expect(find.text('\u26A0 email_is_required'), findsOneWidget);
    expect(find.text('phone_must_be_required'), findsOneWidget);
    expect(find.text('password_must_be_required'), findsOneWidget);
    expect(find.text('confirm_password_must_be_required'), findsOneWidget);
  });

  testWidgets('hides sign-in prompt while loading and guest link pops back',
      (tester) async {
    _phoneView(tester);
    final auth = _FakeAuthController();
    final splash = _FakeSplashController(ConfigModel(
        emailVerification: false, phoneVerification: false));
    final profile = _FakeProfileController();
    addTearDown(auth.dispose);
    addTearDown(splash.dispose);
    addTearDown(profile.dispose);

    await tester.pumpWidget(_host(
      auth: auth,
      splash: splash,
      profile: profile,
      child: Builder(
        builder: (context) => ElevatedButton(
          onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
            builder: (_) => Scaffold(
              body: SingleChildScrollView(
                child: SignUpWidget(fromLogout: false, fromPage: 'cart'),
              ),
            ),
          )),
          child: const Text('open-signup'),
        ),
      ),
    ));
    await tester.tap(find.text('open-signup'));
    await tester.pumpAndSettle();

    expect(find.text('already_have_account'), findsOneWidget);
    await tester.ensureVisible(find.text('already_have_account'));
    await tester.tap(find.text('already_have_account'));
    await tester.pumpAndSettle();
    expect(auth.guestIdCalls, 1);
    expect(find.byType(SignUpWidget), findsNothing);
    expect(find.text('open-signup'), findsOneWidget);

    await tester.tap(find.text('open-signup'));
    await tester.pumpAndSettle();
    auth.loading = true;
    auth.notifyListeners();
    await tester.pump();
    expect(find.text('already_have_account'), findsNothing);
    expect(tester.widget<CustomButton>(find.byType(CustomButton)).isLoading,
        isTrue);
  });

  testWidgets('route reports errors through snackbar and verifies email or phone',
      (tester) async {
    _phoneView(tester);
    final auth = _FakeAuthController();
    final splash = _FakeSplashController(ConfigModel(
        emailVerification: true, phoneVerification: false));
    final profile = _FakeProfileController();
    addTearDown(auth.dispose);
    addTearDown(splash.dispose);
    addTearDown(profile.dispose);

    await tester.pumpWidget(
        _host(auth: auth, splash: splash, profile: profile));
    await tester.pump();
    final state = tester.state<SignUpWidgetState>(find.byType(SignUpWidget));

    await state.route(false, null, null, 'boom');
    await tester.pump();
    expect(find.text('boom'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(2), 'user@example.com');
    auth.emailOtpResult = ApiResponseModel.withSuccess(Response(
        requestOptions: RequestOptions(path: '/'),
        statusCode: 200,
        data: {'resend_time': 30}));
    await state.route(true, 'token', 'temp-email', null);
    await tester.pump();
    expect(auth.sendEmailOtpCalls, [('user@example.com', 'temp-email')]);
    expect(auth.updatedEmails, ['user@example.com']);

    splash.configModel!.emailVerification = false;
    splash.configModel!.phoneVerification = true;
    await tester.enterText(fields.at(3), '01012345678');
    auth.phoneOtpResult = ResponseModel('tok', true);
    await state.route(true, null, 'temp-phone', null);
    await tester.pump();
    expect(auth.sendPhoneOtpCalls, [('+201012345678', 'temp-phone')]);
    expect(auth.updatedPhones, ['+201012345678']);
  });

  testWidgets('route default completion refreshes profile and clears fields',
      (tester) async {
    _phoneView(tester);
    final auth = _FakeAuthController();
    final splash = _FakeSplashController(ConfigModel(
        emailVerification: false, phoneVerification: false));
    final profile = _FakeProfileController();
    addTearDown(auth.dispose);
    addTearDown(splash.dispose);
    addTearDown(profile.dispose);

    await tester.pumpWidget(
        _host(auth: auth, splash: splash, profile: profile));
    await tester.pump();
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'أحمد');
    await tester.enterText(fields.at(1), 'علي');
    await tester.enterText(fields.at(2), 'a@b.com');
    await tester.enterText(fields.at(3), '01012345678');
    await tester.enterText(fields.at(4), '12345678');
    await tester.enterText(fields.at(5), '12345678');
    await tester.pump();

    final state = tester.state<SignUpWidgetState>(find.byType(SignUpWidget));
    await state.route(true, null, null, null);
    await tester.pump();

    expect(profile.getUserInfoCalls, 1);
    final texts = tester
        .widgetList<EditableText>(find.byType(EditableText))
        .map((editable) => editable.controller.text)
        .toList();
    expect(texts, everyElement(isEmpty));
  });
}
