import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_sixvalley_ecommerce/data/datasource/remote/dio/dio_client.dart';
import 'package:flutter_sixvalley_ecommerce/data/datasource/remote/dio/logging_interceptor.dart';
import 'package:flutter_sixvalley_ecommerce/di_container.dart' as di;
import 'package:flutter_sixvalley_ecommerce/features/auth/controllers/auth_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/auth/domain/services/auth_service_interface.dart';
import 'package:flutter_sixvalley_ecommerce/features/more/widgets/logout_confirm_bottom_sheet_widget.dart';
import 'package:flutter_sixvalley_ecommerce/features/product/controllers/product_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/profile/controllers/profile_contrroller.dart';
import 'package:flutter_sixvalley_ecommerce/features/profile/domain/models/profile_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/profile/widgets/delete_account_bottom_sheet_widget.dart';
import 'package:flutter_sixvalley_ecommerce/features/setting/screens/settings_screen.dart';
import 'package:flutter_sixvalley_ecommerce/features/setting/widgets/select_language_bottom_sheet_widget.dart';
import 'package:flutter_sixvalley_ecommerce/features/splash/controllers/splash_controller.dart';
import 'package:flutter_sixvalley_ecommerce/localization/app_localization.dart';
import 'package:flutter_sixvalley_ecommerce/localization/controllers/localization_controller.dart';
import 'package:flutter_sixvalley_ecommerce/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeAuthService implements AuthServiceInterface {
  bool loggedIn;
  _FakeAuthService(this.loggedIn);

  @override
  bool isLoggedIn() => loggedIn;

  @override
  String getUserToken() => loggedIn ? 'token-1' : '';

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeProfileController extends ProfileController {
  final ProfileModel? _fakeUser;
  String? fetchedUserId;

  _FakeProfileController({ProfileModel? user, this.fetchedUserId})
      : _fakeUser = user,
        super(profileServiceInterface: null);

  @override
  ProfileModel? get userInfoModel => _fakeUser;

  @override
  Future<String> getUserInfo(BuildContext context) async {
    return fetchedUserId ?? '-1';
  }
}

class _SettingsAdapter implements HttpClientAdapter {
  final List<RequestOptions> requests = [];
  int passwordStatusCode = 200;
  String passwordBody = '{"message":"ok"}';

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return ResponseBody.fromString(
      passwordBody,
      passwordStatusCode,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

class _SyncAppLocalizationDelegate
    extends LocalizationsDelegate<AppLocalization> {
  final AppLocalization localization;
  const _SyncAppLocalizationDelegate(this.localization);

  @override
  bool isSupported(Locale locale) => true;

  @override
  Future<AppLocalization> load(Locale locale) =>
      SynchronousFuture<AppLocalization>(localization);

  @override
  bool shouldReload(covariant _SyncAppLocalizationDelegate old) =>
      old.localization != localization;
}

void main() {
  late _SettingsAdapter adapter;
  late DioClient dioClient;
  late LocalizationController localization;
  late SplashController splash;
  late ProductController product;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    adapter = _SettingsAdapter();
    dioClient = DioClient(
      'https://example.test',
      Dio()..httpClientAdapter = adapter,
      loggingInterceptor: LoggingInterceptor(),
      sharedPreferences: prefs,
    );
    di.sl.registerSingleton<DioClient>(dioClient);
    localization = LocalizationController(
      sharedPreferences: prefs,
      dioClient: dioClient,
    );
    splash = SplashController(splashServiceInterface: null);
    product = ProductController(productServiceInterface: null);
  });

  tearDown(() async {
    localization.dispose();
    splash.dispose();
    product.dispose();
    await di.sl.reset();
  });

  Future<void> pumpSettings(
    WidgetTester tester, {
    required bool loggedIn,
    Locale locale = const Locale('en'),
    ProfileModel? user,
    String? fetchedUserId,
  }) async {
    final auth =
        AuthController(authServiceInterface: _FakeAuthService(loggedIn));
    final profile = _FakeProfileController(
      user: user,
      fetchedUserId: fetchedUserId,
    );
    addTearDown(auth.dispose);
    addTearDown(profile.dispose);

    final appLocalization = AppLocalization(locale);
    await tester.runAsync(appLocalization.load);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthController>.value(value: auth),
          ChangeNotifierProvider<ProfileController>.value(value: profile),
          ChangeNotifierProvider<SplashController>.value(value: splash),
          ChangeNotifierProvider<LocalizationController>.value(
              value: localization),
          ChangeNotifierProvider<ProductController>.value(value: product),
        ],
        child: MaterialApp(
          navigatorKey: navigatorKey,
          locale: locale,
          supportedLocales: const [Locale('en'), Locale('ar')],
          localizationsDelegates: [
            _SyncAppLocalizationDelegate(appLocalization),
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: const SettingsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('guest user sees only Preferences and Language in English and Arabic',
      (tester) async {
    await pumpSettings(tester, loggedIn: false, locale: const Locale('en'));
    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('Preferences'), findsOneWidget);
    expect(find.text('Language'), findsOneWidget);
    expect(find.text('English'), findsOneWidget);
    expect(find.text('Security'), findsNothing);
    expect(find.text('Account'), findsNothing);

    await pumpSettings(tester, loggedIn: false, locale: const Locale('ar'));
    expect(find.text('الإعدادات'), findsOneWidget);
    expect(find.text('التفضيلات'), findsOneWidget);
    expect(find.text('اللغة'), findsOneWidget);
    expect(find.text('العربية'), findsOneWidget);
    expect(find.text('الأمان'), findsNothing);
    expect(find.text('الحساب'), findsNothing);
  });

  testWidgets('tapping Language sets splash fromSetting true while open and false after close',
      (tester) async {
    await pumpSettings(tester, loggedIn: false, locale: const Locale('en'));
    expect(splash.fromSetting, isFalse);

    await tester.tap(find.text('Language'));
    await tester.pumpAndSettle();
    expect(find.byType(SelectLanguageBottomSheetWidget), findsOneWidget);
    expect(splash.fromSetting, isTrue);

    Navigator.of(tester.element(find.byType(SelectLanguageBottomSheetWidget)))
        .pop();
    await tester.pumpAndSettle();
    expect(splash.fromSetting, isFalse);
  });

  testWidgets('logged in user sees Security and Account sections and can open Sign out and Delete sheets',
      (tester) async {
    await pumpSettings(
      tester,
      loggedIn: true,
      user: ProfileModel(id: 55),
    );

    expect(find.text('Security'), findsOneWidget);
    expect(find.text('Change password'), findsOneWidget);
    expect(find.text('Account'), findsOneWidget);
    expect(find.text('Sign out'), findsOneWidget);
    expect(find.text('Delete account'), findsOneWidget);

    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();
    expect(find.byType(LogoutCustomBottomSheetWidget), findsOneWidget);
    Navigator.of(tester.element(find.byType(LogoutCustomBottomSheetWidget)))
        .pop();
    await tester.pumpAndSettle();

    await tester.tap(find.text('Delete account'));
    await tester.pumpAndSettle();
    expect(find.byType(DeleteAccountBottomSheet), findsOneWidget);
  });

  testWidgets('Change password validates inputs, shows incorrect current password error, and succeeds on 200',
      (tester) async {
    await pumpSettings(
      tester,
      loggedIn: true,
      user: ProfileModel(id: 55),
    );

    await tester.tap(find.text('Change password'));
    await tester.pumpAndSettle();
    expect(find.text('Current password'), findsOneWidget);

    // Trigger validation errors.
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Enter the current password'), findsOneWidget);
    expect(find.text('Enter at least 8 characters'), findsOneWidget);
    expect(adapter.requests, isEmpty);

    // Fill mismatched confirmation.
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'oldpass123');
    await tester.enterText(fields.at(1), 'newpass123');
    await tester.enterText(fields.at(2), 'different1');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('The passwords do not match'), findsOneWidget);
    expect(adapter.requests, isEmpty);

    // Submit with 422 current_password error.
    adapter.passwordStatusCode = 422;
    adapter.passwordBody = '{"errors":{"current_password":["Wrong"]}}';
    await tester.enterText(fields.at(2), 'newpass123');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(adapter.requests, hasLength(1));
    expect(adapter.requests.single.path,
        '/api/v1/customer/account-settings/password');
    expect(adapter.requests.single.data, {
      'current_password': 'oldpass123',
      'password': 'newpass123',
      'password_confirmation': 'newpass123',
    });
    expect(find.text('The current password is incorrect.'), findsOneWidget);

    // Submit with 200 success -> pops back to SettingsScreen with SnackBar.
    adapter.passwordStatusCode = 200;
    adapter.passwordBody = '{"message":"ok"}';
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('Password changed.'), findsOneWidget);
  });
}
