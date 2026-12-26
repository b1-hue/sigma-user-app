import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_sixvalley_ecommerce/features/auth/controllers/auth_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/auth/controllers/facebook_login_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/auth/controllers/google_login_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/auth/widgets/existing_account_bottom_sheet.dart';
import 'package:flutter_sixvalley_ecommerce/features/auth/widgets/only_social_login_widget.dart';
import 'package:flutter_sixvalley_ecommerce/features/profile/domain/models/profile_model.dart';
import 'package:flutter_sixvalley_ecommerce/main.dart';
import 'package:flutter_sixvalley_ecommerce/utill/images.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:provider/provider.dart';

class _FakeAuthController extends Fake
    with ChangeNotifier
    implements AuthController {
  bool loading = false;
  int guestIdCalls = 0;

  @override
  bool get isLoading => loading;

  @override
  bool get isPhoneNumberVerificationButtonLoading => false;

  @override
  Future<void> getGuestIdUrl() async {
    guestIdCalls++;
  }
}

class _FakeGoogleController extends Fake
    with ChangeNotifier
    implements GoogleSignInController {
  int loginCalls = 0;

  @override
  Future<void> login() async {
    loginCalls++;
  }

  @override
  GoogleSignInAccount? get googleAccount => null;
}

class _FakeFacebookController extends Fake
    with ChangeNotifier
    implements FacebookLoginController {
  int loginCalls = 0;

  @override
  Future<void> login() async {
    loginCalls++;
  }
}

Widget _host({
  required _FakeAuthController auth,
  _FakeGoogleController? google,
  _FakeFacebookController? facebook,
  GlobalKey<NavigatorState>? key,
  Widget widget = const OnlySocialLoginWidget(),
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<AuthController>.value(value: auth),
      ChangeNotifierProvider<GoogleSignInController>.value(
          value: google ?? _FakeGoogleController()),
      ChangeNotifierProvider<FacebookLoginController>.value(
          value: facebook ?? _FakeFacebookController()),
    ],
    child: MaterialApp(
      navigatorKey: key,
      home: widget,
    ),
  );
}

void _wideView(WidgetTester tester) {
  tester.view.physicalSize = const Size(600, 1000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  testWidgets('renders logo, social options, divider and guest link',
      (tester) async {
    _wideView(tester);

    final auth = _FakeAuthController();
    addTearDown(auth.dispose);
    await tester.pumpWidget(_host(auth: auth));

    final popScope = find.byWidgetPredicate((widget) => widget is PopScope);
    expect(popScope, findsOneWidget);
    expect(tester.widget<PopScope>(popScope).canPop, isFalse);
    expect(find.image(const AssetImage(Images.sigmaPrimaryLogo)),
        findsOneWidget);
    expect(find.text('on_boarding_title_one Sigma'), findsOneWidget);
    expect(find.text('continue_with_google'), findsOneWidget);
    expect(find.text('continue_with_facebook'), findsOneWidget);
    expect(find.text('continue_with_apple'), findsNothing);
    expect(find.text('OR'), findsOneWidget);
    expect(find.text('continue_as guest', findRichText: true), findsOneWidget);
  });

  testWidgets('shows Apple option only on iOS', (tester) async {
    _wideView(tester);
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);

    final auth = _FakeAuthController();
    addTearDown(auth.dispose);
    await tester.pumpWidget(_host(auth: auth));

    expect(find.text('continue_with_apple'), findsOneWidget);
  });

  testWidgets('tapping social buttons invokes the matching login controller',
      (tester) async {
    _wideView(tester);

    final auth = _FakeAuthController();
    final google = _FakeGoogleController();
    final facebook = _FakeFacebookController();
    addTearDown(auth.dispose);
    await tester.pumpWidget(
        _host(auth: auth, google: google, facebook: facebook));

    await tester.tap(find.text('continue_with_google'));
    await tester.pump();
    expect(google.loginCalls, 1);

    await tester.tap(find.text('continue_with_facebook'));
    await tester.pump();
    expect(facebook.loginCalls, 1);
  });

  testWidgets('guest login awaits guest id once and ignores taps while loading',
      (tester) async {
    _wideView(tester);

    final auth = _FakeAuthController();
    addTearDown(auth.dispose);
    await tester.pumpWidget(_host(auth: auth));

    await tester.tapOnText(find.textRange.ofSubstring('guest'));
    await tester.pump();
    expect(auth.guestIdCalls, 1);

    auth.loading = true;
    auth.notifyListeners();
    await tester.pump();
    await tester.tapOnText(find.textRange.ofSubstring('guest'));
    await tester.pump();
    expect(auth.guestIdCalls, 1);
  });

  testWidgets('route shows error snackbars and opens existing account sheet',
      (tester) async {
    _wideView(tester);

    final auth = _FakeAuthController();
    addTearDown(auth.dispose);
    await tester.pumpWidget(_host(auth: auth, key: navigatorKey));
    final dynamic state = tester.state(find.byType(OnlySocialLoginWidget));

    await state.route(false, null, null, null, 'login failed', 'google');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('login failed'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();

    await state.route(true, null, null, null, 'still failed', null);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('still failed'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();

    final profile = ProfileModel(
        fName: 'أحمد', lName: 'علي', email: 'a@example.com', phone: '0100');
    await state.route(true, null, null, profile, null, 'google');
    await tester.pumpAndSettle();
    expect(find.byType(ExistingAccountBottomSheet), findsOneWidget);
    expect(find.text('أحمد علي'), findsOneWidget);
  });
}
