import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_sixvalley_ecommerce/data/datasource/remote/dio/dio_client.dart';
import 'package:flutter_sixvalley_ecommerce/di_container.dart' as di;
import 'package:flutter_sixvalley_ecommerce/features/auth/controllers/auth_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/cart/controllers/cart_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/cart/domain/models/cart_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/more/screens/more_screen_view.dart';
import 'package:flutter_sixvalley_ecommerce/features/profile/controllers/profile_contrroller.dart';
import 'package:flutter_sixvalley_ecommerce/features/profile/domain/models/profile_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/splash/controllers/splash_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/splash/domain/models/config_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/wishlist/controllers/wishlist_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/wishlist/domain/models/wishlist_model.dart';
import 'package:flutter_sixvalley_ecommerce/localization/app_localization.dart';
import 'package:flutter_sixvalley_ecommerce/localization/controllers/localization_controller.dart';
import 'package:flutter_sixvalley_ecommerce/theme/light_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

class _Labels extends AppLocalization {
  _Labels(super.locale)
      : values = jsonDecode(
            File('assets/language/${locale.languageCode}.json')
                .readAsStringSync()) as Map<String, dynamic>;
  final Map<String, dynamic> values;
  @override
  String? translate(String? key) => values[key]?.toString() ?? key;
}

class _LabelsDelegate extends LocalizationsDelegate<AppLocalization> {
  const _LabelsDelegate();
  @override
  bool isSupported(Locale locale) => true;
  @override
  Future<AppLocalization> load(Locale locale) =>
      SynchronousFuture(_Labels(locale));
  @override
  bool shouldReload(covariant LocalizationsDelegate<AppLocalization> old) =>
      false;
}

class _FakeAuth extends Fake with ChangeNotifier implements AuthController {
  _FakeAuth(this.loggedIn);
  final bool loggedIn;
  @override
  bool isLoggedIn() => loggedIn;
}

class _FakeProfile extends Fake
    with ChangeNotifier
    implements ProfileController {
  _FakeProfile([this.profile]);
  ProfileModel? profile;
  final List<String> userInfoCalls = [];
  @override
  ProfileModel? get userInfoModel => profile;
  @override
  Future<String> getUserInfo(BuildContext context) async {
    userInfoCalls.add('get');
    return 'success';
  }
}

class _FakeLocalization extends Fake
    with ChangeNotifier
    implements LocalizationController {
  @override
  bool get isLtr => true;
}

class _FakeCart extends Fake with ChangeNotifier implements CartController {
  @override
  List<CartModel> cartList = [];
}

class _FakeWishlist extends Fake
    with ChangeNotifier
    implements WishListController {
  @override
  List<WishlistModel>? get wishList => null;
}

class _FakeSplash extends Fake with ChangeNotifier implements SplashController {
  @override
  ConfigModel get configModel => ConfigModel(softwareVersion: '3.2.1');
}

class _FakeDio extends Fake implements DioClient {
  int communicationCalls = 0;
  int overviewCalls = 0;
  int limitCalls = 0;
  bool failOverview = false;
  Map<String, dynamic> overview = {
    'purchase_balance': 1234567.89,
    'purchase_enabled': true,
    'tax_enabled': false,
    'subscription': {
      'active': true,
      'remaining_days': 5,
      'package_name': 'Gold',
    },
  };
  Map<String, dynamic> communication = {
    'messages': {'total': 3},
    'notifications': {'total': 120},
  };

  @override
  Future<Response> get(
    String uri, {
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    ProgressCallback? onReceiveProgress,
  }) async {
    Response ok(Object data) => Response(
          requestOptions: RequestOptions(path: uri),
          statusCode: 200,
          data: data,
        );
    if (uri == '/api/v1/customer/communication') {
      communicationCalls++;
      return ok(communication);
    }
    if (uri == '/api/v1/customer/wallet/overview') {
      overviewCalls++;
      if (failOverview) {
        throw DioException(
            requestOptions: RequestOptions(path: uri),
            response: Response(
                requestOptions: RequestOptions(path: uri), statusCode: 500));
      }
      return ok(overview);
    }
    if (uri == '/api/v1/customer/purchasing-limit') {
      limitCalls++;
      return ok({'limit': null});
    }
    return ok(const {});
  }
}

Widget _app({
  required bool loggedIn,
  required _FakeProfile profile,
  required _FakeDio dio,
  Locale locale = const Locale('en'),
  TextDirection direction = TextDirection.ltr,
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<AuthController>.value(value: _FakeAuth(loggedIn)),
      ChangeNotifierProvider<ProfileController>.value(value: profile),
      ChangeNotifierProvider<LocalizationController>.value(
          value: _FakeLocalization()),
      ChangeNotifierProvider<CartController>.value(value: _FakeCart()),
      ChangeNotifierProvider<WishListController>.value(value: _FakeWishlist()),
      ChangeNotifierProvider<SplashController>.value(value: _FakeSplash()),
    ],
    child: MaterialApp(
      theme: light(),
      locale: locale,
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: const [
        _LabelsDelegate(),
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: Directionality(
        textDirection: direction,
        child: const MoreScreen(),
      ),
    ),
  );
}

void main() {
  late _FakeDio dio;

  setUp(() {
    dio = _FakeDio();
    di.sl.registerSingleton<DioClient>(dio);
  });

  tearDown(() async => di.sl.reset());

  testWidgets('guest profile shows profile header, quick actions and guest menus',
      (tester) async {
    final profile = _FakeProfile();
    await tester.pumpWidget(
        _app(loggedIn: false, profile: profile, dio: dio));
    await tester.pumpAndSettle();

    expect(find.text('Welcome to Sigma'), findsOneWidget);
    expect(find.text('Sign In'), findsOneWidget);
    expect(find.text('Cart'), findsOneWidget);
    expect(find.text('Wishlist'), findsOneWidget);
    expect(find.text('Offers'), findsOneWidget);
    expect(find.text('Track orders'), findsOneWidget);
    expect(find.text('Buy now, pay later'), findsOneWidget);
    expect(find.text('Medical devices'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);
    // Guest sign-in section.
    expect(find.text('Sign in'), findsOneWidget);
    expect(find.text('Forgot password?'), findsOneWidget);
    expect(find.text('Sign out'), findsNothing);
    expect(profile.userInfoCalls, isEmpty);
    expect(dio.overviewCalls, 0);
  });

  testWidgets('guest profile in RTL uses Arabic menu titles', (tester) async {
    await tester.pumpWidget(_app(
      loggedIn: false,
      profile: _FakeProfile(),
      dio: dio,
      locale: const Locale('ar'),
      direction: TextDirection.rtl,
    ));
    await tester.pumpAndSettle();
    expect(find.text('سلة المشتريات'), findsOneWidget);
    expect(find.text('المفضلة'), findsOneWidget);
    expect(find.text('العروض'), findsOneWidget);
    expect(find.text('اشترِ الآن وادفع لاحقًا'), findsOneWidget);
    expect(find.text('الأجهزة الطبية'), findsOneWidget);
    expect(find.text('تسجيل الدخول'), findsWidgets);
    expect(find.text('نسيت كلمة المرور؟'), findsOneWidget);
  });

  testWidgets('logged-in profile shows account overview, quick blocks and member menus',
      (tester) async {
    tester.view.physicalSize = const Size(500, 2200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    final profile =
        _FakeProfile(ProfileModel(id: 1, fName: 'Ahmed', lName: 'Ali'));
    await tester.pumpWidget(_app(loggedIn: true, profile: profile, dio: dio));
    await tester.pumpAndSettle();

    expect(profile.userInfoCalls, ['get']);
    expect(find.text('Ahmed Ali'), findsOneWidget);
    expect(find.textContaining('C000001'), findsOneWidget);
    expect(find.text('Wallet balance'), findsOneWidget);
    expect(find.text('1.2M EGP'), findsOneWidget);
    expect(find.text('Deposit to wallet balance'), findsOneWidget);
    expect(find.text('Package'), findsOneWidget);
    expect(find.text('Gold'), findsOneWidget);
    expect(find.text('5 days left'), findsOneWidget);
    expect(find.text('Package details'), findsOneWidget);
    // Quick blocks labels and unread badges.
    expect(find.text('Notifications'), findsOneWidget);
    expect(find.text('Messages'), findsOneWidget);
    expect(find.text('Orders'), findsWidgets);
    expect(find.text('99+'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    // Member menus.
    expect(find.text('Profile'), findsWidgets);
    expect(find.text('Wallet'), findsOneWidget);
    expect(find.text('Packages'), findsOneWidget);
    expect(find.text('Buy now, pay later'), findsOneWidget);
    expect(find.text('Medical devices'), findsOneWidget);
    expect(find.text('Track orders'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('Sign out'), findsOneWidget);
    expect(dio.overviewCalls, 1);
    expect(dio.communicationCalls, greaterThanOrEqualTo(1));
    expect(dio.limitCalls, greaterThanOrEqualTo(1));

    // Dispose timers cleanly.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('wallet overview failure shows retry and retry loads balance',
      (tester) async {
    tester.view.physicalSize = const Size(500, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    dio.failOverview = true;
    dio.overview = {
      'purchase_balance': 2500.5,
      'purchase_enabled': true,
      'tax_enabled': false,
    };
    await tester.pumpWidget(_app(
        loggedIn: true, profile: _FakeProfile(), dio: dio));
    await tester.pumpAndSettle();
    final retry = find.text('Unable to load wallet. Tap to retry');
    expect(retry, findsOneWidget);
    expect(find.byIcon(Icons.refresh_rounded), findsOneWidget);

    dio.failOverview = false;
    await tester.tap(retry);
    await tester.pumpAndSettle();
    expect(dio.overviewCalls, 2);
    expect(find.text('2.5K EGP'), findsOneWidget);
    expect(find.text('Subscribe or renew'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });
}
