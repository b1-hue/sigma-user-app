import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_sixvalley_ecommerce/common/basewidget/custom_loader_widget.dart';
import 'package:flutter_sixvalley_ecommerce/common/basewidget/custom_textfield_widget.dart';
import 'package:flutter_sixvalley_ecommerce/data/datasource/remote/dio/dio_client.dart';
import 'package:flutter_sixvalley_ecommerce/data/datasource/remote/dio/logging_interceptor.dart';
import 'package:flutter_sixvalley_ecommerce/data/model/response_model.dart';
import 'package:flutter_sixvalley_ecommerce/di_container.dart' as di;
import 'package:flutter_sixvalley_ecommerce/features/auth/controllers/auth_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/profile/controllers/profile_contrroller.dart';
import 'package:flutter_sixvalley_ecommerce/features/profile/domain/models/profile_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/profile/screens/profile_screen1.dart';
import 'package:flutter_sixvalley_ecommerce/features/splash/controllers/splash_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/splash/domain/models/config_model.dart';
import 'package:flutter_sixvalley_ecommerce/localization/app_localization.dart';
import 'package:flutter_sixvalley_ecommerce/main.dart' show navigatorKey;

class _TestLabels extends AppLocalization {
  _TestLabels(super.locale)
      : _values = jsonDecode(
          File('assets/language/${locale.languageCode}.json').readAsStringSync(),
        ) as Map<String, dynamic>;

  final Map<String, dynamic> _values;

  @override
  String? translate(String? key) => _values[key]?.toString() ?? '$key';
}

class _SyncLabelsDelegate extends LocalizationsDelegate<AppLocalization> {
  const _SyncLabelsDelegate(this.labels);
  final AppLocalization labels;

  @override
  bool isSupported(Locale locale) => true;

  @override
  Future<AppLocalization> load(Locale locale) =>
      SynchronousFuture<AppLocalization>(labels);

  @override
  bool shouldReload(covariant _SyncLabelsDelegate old) => old.labels != labels;
}

class _ProfileAdapter implements HttpClientAdapter {
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    if (options.path.contains('contact-phones')) {
      return ResponseBody.fromString(jsonEncode({'phones': []}), 200,
          headers: {
            Headers.contentTypeHeader: ['application/json'],
          });
    }
    return ResponseBody.fromString('{}', 200, headers: {
      Headers.contentTypeHeader: ['application/json'],
    });
  }

  @override
  void close({bool force = false}) {}
}

class _ProfileSplash extends Fake
    with ChangeNotifier
    implements SplashController {
  final ConfigModel _config = ConfigModel(
    customerVerification:
        CustomerVerification(status: 0, email: 0, phone: 0),
  );

  @override
  ConfigModel? get configModel => _config;
}

class _ProfileAuth extends Fake with ChangeNotifier implements AuthController {
  bool suspended = false;
  String token = 'token-1';

  @override
  bool get accountSuspended => suspended;

  @override
  String getUserToken() => token;
}

class _FakeProfile extends ProfileController {
  _FakeProfile({ProfileModel? user, this.loading = false})
      : _user = user,
        super(profileServiceInterface: null);

  ProfileModel? _user;
  bool loading;
  ResponseModel nextResponse = ResponseModel('ok', true);
  Completer<ResponseModel>? pendingUpdate;
  final updateCalls =
      <({ProfileModel model, String pass, File? file, String token})>[];
  final getUserInfoCalls = <BuildContext>[];

  @override
  ProfileModel? get userInfoModel => _user;

  @override
  bool get isLoading => loading;

  @override
  Future<ResponseModel> updateUserInfo(
      ProfileModel updateUserModel, String pass, File? file, String token) {
    updateCalls.add(
        (model: updateUserModel, pass: pass, file: file, token: token));
    if (pendingUpdate != null) return pendingUpdate!.future;
    return Future<ResponseModel>.value(nextResponse);
  }

  @override
  Future<String> getUserInfo(BuildContext context) async {
    getUserInfoCalls.add(context);
    return '1';
  }

  void replaceUser(ProfileModel? user) {
    _user = user;
    notifyListeners();
  }
}

class _ProfileHost extends StatelessWidget {
  const _ProfileHost();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: TextButton(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const ProfileScreen1()),
          ),
          child: const Text('open-profile'),
        ),
      ),
    );
  }
}

Finder _field(String label) => find.descendant(
      of: find.byWidgetPredicate((widget) =>
          widget is CustomTextFieldWidget && widget.labelText == label),
      matching: find.byType(TextFormField),
    );

String _fieldText(WidgetTester tester, String label) {
  final field = tester.widget<CustomTextFieldWidget>(find.byWidgetPredicate(
      (widget) => widget is CustomTextFieldWidget && widget.labelText == label));
  return field.controller?.text ?? '';
}

ProfileModel _user({
  String fName = 'Ahmed',
  String lName = 'Ali',
  String phone = '01000000123',
  String email = 'ahmed@example.test',
  String? createdAt = '2026-01-15T10:00:00.000Z',
}) =>
    ProfileModel(
      id: 42,
      fName: fName,
      lName: lName,
      phone: phone,
      email: email,
      createdAt: createdAt,
    );

Future<({_FakeProfile profile, _ProfileAuth auth, _ProfileSplash splash})>
    _pumpProfile(
  WidgetTester tester, {
  ProfileModel? user,
  bool suspended = false,
  bool loading = false,
  bool push = false,
  bool settle = true,
}) async {
  tester.view.physicalSize = const Size(800, 2000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final profile = _FakeProfile(user: user, loading: loading);
  final auth = _ProfileAuth()..suspended = suspended;
  final splash = _ProfileSplash();
  addTearDown(profile.dispose);
  addTearDown(auth.dispose);
  addTearDown(splash.dispose);
  final labels = _TestLabels(const Locale('en'));
  await tester.pumpWidget(MultiProvider(
    providers: [
      ChangeNotifierProvider<ProfileController>.value(value: profile),
      ChangeNotifierProvider<AuthController>.value(value: auth),
      ChangeNotifierProvider<SplashController>.value(value: splash),
    ],
    child: MaterialApp(
      navigatorKey: navigatorKey,
      locale: const Locale('en'),
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: [
        _SyncLabelsDelegate(labels),
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: push ? const _ProfileHost() : const ProfileScreen1(),
    ),
  ));
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
  }
  return (profile: profile, auth: auth, splash: splash);
}

void main() {
  late _ProfileAdapter adapter;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    adapter = _ProfileAdapter();
    di.sl.registerSingleton<DioClient>(DioClient(
      'https://example.test',
      Dio()..httpClientAdapter = adapter,
      loggingInterceptor: LoggingInterceptor(),
      sharedPreferences: await SharedPreferences.getInstance(),
    ));
    adapter.requests.clear();
  });

  tearDown(() async {
    await di.sl.reset();
  });

  testWidgets('shows the loader while the profile is missing', (tester) async {
    await _pumpProfile(tester, user: null, settle: false);

    expect(find.byType(CustomLoaderWidget), findsOneWidget);
    expect(find.text('Update Profile'), findsNothing);
    expect(find.text('Personal details'), findsNothing);
  });

  testWidgets('renders profile details, sections and synced controllers',
      (tester) async {
    final user = _user();
    await _pumpProfile(tester, user: user);

    expect(find.text('Ahmed Ali'), findsOneWidget);
    expect(find.textContaining('Customer no.'), findsOneWidget);
    expect(find.textContaining('C000042'), findsOneWidget);
    expect(find.text('Account'), findsOneWidget);
    expect(find.text('Account status'), findsOneWidget);
    expect(find.text('Active'), findsOneWidget);
    expect(find.text('Member since'), findsOneWidget);
    expect(find.text('Saved addresses'), findsOneWidget);
    expect(find.text('Personal details'), findsOneWidget);
    expect(find.text('Mobile numbers'), findsOneWidget);
    expect(find.text('Change password'), findsOneWidget);
    expect(find.text('Update Profile'), findsOneWidget);
    expect(find.byIcon(Icons.person_rounded), findsOneWidget);
    expect(find.byIcon(Icons.photo_camera_rounded), findsOneWidget);
    expect(_fieldText(tester, 'First name'), 'Ahmed');
    expect(_fieldText(tester, 'Last name'), 'Ali');
    expect(_fieldText(tester, 'Email'), 'ahmed@example.test');
    expect(_fieldText(tester, 'Main number'), '01000000123');
  });

  testWidgets('suspended account shows suspended status', (tester) async {
    await _pumpProfile(tester, user: _user(), suspended: true);

    expect(find.text('Suspended'), findsOneWidget);
    expect(find.text('Active'), findsNothing);
    expect(find.byIcon(Icons.pause_circle_outline), findsOneWidget);
  });

  testWidgets('missing optional profile fields hide number and member since',
      (tester) async {
    final user = ProfileModel(fName: 'Solo', lName: 'User', phone: '', email: '');
    await _pumpProfile(tester, user: user);

    expect(find.text('Member since'), findsNothing);
    expect(find.textContaining('Customer no.'), findsNothing);
    expect(find.text('Update Profile'), findsOneWidget);
  });

  testWidgets('loading profile shows spinner instead of update button',
      (tester) async {
    await _pumpProfile(tester, user: _user(), loading: true, settle: false);

    expect(find.text('Update Profile'), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('external profile changes keep untouched fields in sync',
      (tester) async {
    final env = await _pumpProfile(tester, user: _user());
    await tester.enterText(_field('First name'), 'Edited');
    await tester.pump();

    env.profile.replaceUser(ProfileModel(
      id: 42,
      fName: 'Server',
      lName: 'Ali',
      phone: '01000000123',
      email: 'new@example.test',
      createdAt: '2026-01-15T10:00:00.000Z',
    ));
    await tester.pumpAndSettle();

    expect(_fieldText(tester, 'First name'), 'Edited');
    expect(_fieldText(tester, 'Last name'), 'Ali');
    expect(_fieldText(tester, 'Email'), 'new@example.test');
    expect(find.text('Server Ali'), findsOneWidget);
  });

  testWidgets('untouched form is rejected with the change message',
      (tester) async {
    final env = await _pumpProfile(tester, user: _user());

    await tester.tap(find.text('Update Profile'));
    await tester.pumpAndSettle();

    expect(env.profile.updateCalls, isEmpty);
    expect(find.text('Change something to update'), findsOneWidget);
  });

  testWidgets('first name is required', (tester) async {
    final env = await _pumpProfile(tester, user: _user());
    await tester.enterText(_field('First name'), '');

    await tester.tap(find.text('Update Profile'));
    await tester.pumpAndSettle();

    expect(env.profile.updateCalls, isEmpty);
    expect(find.text('First name is required'), findsOneWidget);
  });

  testWidgets('last name is required', (tester) async {
    final env = await _pumpProfile(tester, user: _user());
    await tester.enterText(_field('Last name'), '');

    await tester.tap(find.text('Update Profile'));
    await tester.pumpAndSettle();

    expect(env.profile.updateCalls, isEmpty);
    expect(find.text('Last name is required'), findsOneWidget);
  });

  testWidgets('phone number is required', (tester) async {
    final env = await _pumpProfile(tester, user: _user());
    await tester.enterText(_field('Main number'), '');

    await tester.tap(find.text('Update Profile'));
    await tester.pumpAndSettle();

    expect(env.profile.updateCalls, isEmpty);
    expect(find.text('Phone number is required'), findsOneWidget);
  });

  testWidgets('short password is rejected', (tester) async {
    final env = await _pumpProfile(tester, user: _user());
    await tester.enterText(_field('Password'), 'short');

    await tester.tap(find.text('Update Profile'));
    await tester.pumpAndSettle();

    expect(env.profile.updateCalls, isEmpty);
    expect(find.text('Password should be minimum 8 character'), findsOneWidget);
  });

  testWidgets('changing password requires the current password',
      (tester) async {
    final env = await _pumpProfile(tester, user: _user());
    await tester.enterText(_field('Password'), 'newpass12');

    await tester.tap(find.text('Update Profile'));
    await tester.pumpAndSettle();

    expect(env.profile.updateCalls, isEmpty);
    expect(find.text('أدخل كلمة المرور الحالية لتغييرها.'), findsOneWidget);
  });

  testWidgets('mismatched confirmation is rejected', (tester) async {
    final env = await _pumpProfile(tester, user: _user());
    await tester.enterText(_field('Current password'), 'oldpass1');
    await tester.enterText(_field('Password'), 'newpass12');
    await tester.enterText(_field('Confirm Password'), 'different1');

    await tester.tap(find.text('Update Profile'));
    await tester.pumpAndSettle();

    expect(env.profile.updateCalls, isEmpty);
    expect(find.text('Confirm password not matched'), findsOneWidget);
  });

  testWidgets('successful update sends edited values and clears passwords',
      (tester) async {
    final user = _user();
    final env = await _pumpProfile(tester, user: user);
    await tester.enterText(_field('First name'), 'NewFirst');
    await tester.enterText(_field('Email'), 'new@example.test');
    await tester.enterText(_field('Main number'), '01000000999');
    await tester.enterText(_field('Current password'), 'oldpass1');
    await tester.enterText(_field('Password'), 'newpass12');
    await tester.enterText(_field('Confirm Password'), 'newpass12');

    await tester.tap(find.text('Update Profile'));
    await tester.pumpAndSettle();

    expect(env.profile.updateCalls, hasLength(1));
    final call = env.profile.updateCalls.single;
    expect(call.model.fName, 'NewFirst');
    expect(call.model.lName, 'Ali');
    expect(call.model.phone, '01000000999');
    expect(call.model.email, 'new@example.test');
    expect(call.model.method, 'put');
    expect(call.model.currentPassword, 'oldpass1');
    expect(call.pass, 'newpass12');
    expect(call.file, isNull);
    expect(call.token, 'token-1');
    expect(env.profile.getUserInfoCalls, hasLength(1));
    expect(find.text('Profile info updated successfully'), findsOneWidget);
    expect(_fieldText(tester, 'Current password'), '');
    expect(_fieldText(tester, 'Password'), '');
    expect(_fieldText(tester, 'Confirm Password'), '');
  });

  testWidgets('failed update shows the server message and keeps passwords',
      (tester) async {
    final env = await _pumpProfile(tester, user: _user());
    env.profile.nextResponse = ResponseModel('Something went wrong', false);
    await tester.enterText(_field('First name'), 'NewFirst');
    await tester.enterText(_field('Current password'), 'oldpass1');
    await tester.enterText(_field('Password'), 'newpass12');
    await tester.enterText(_field('Confirm Password'), 'newpass12');

    await tester.tap(find.text('Update Profile'));
    await tester.pumpAndSettle();

    expect(env.profile.updateCalls, hasLength(1));
    expect(env.profile.getUserInfoCalls, isEmpty);
    expect(find.text('Something went wrong'), findsOneWidget);
    expect(_fieldText(tester, 'Current password'), 'oldpass1');
    expect(_fieldText(tester, 'Password'), 'newpass12');
  });

  testWidgets(
      'regression: completing update after leaving the screen does not touch disposed state',
      (tester) async {
    final env = await _pumpProfile(tester, user: _user(), push: true);
    await tester.tap(find.text('open-profile'));
    await tester.pumpAndSettle();
    expect(find.text('Update Profile'), findsOneWidget);

    await tester.enterText(_field('First name'), 'NewFirst');
    await tester.enterText(_field('Current password'), 'oldpass1');
    await tester.enterText(_field('Password'), 'newpass12');
    await tester.enterText(_field('Confirm Password'), 'newpass12');
    env.profile.pendingUpdate = Completer<ResponseModel>();
    await tester.tap(find.text('Update Profile'));
    await tester.pump();
    expect(env.profile.updateCalls, hasLength(1));

    navigatorKey.currentState!.pop();
    await tester.pumpAndSettle();
    expect(find.text('open-profile'), findsOneWidget);
    expect(find.text('Update Profile'), findsNothing);

    env.profile.pendingUpdate!.complete(ResponseModel('Saved', true));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(env.profile.getUserInfoCalls, hasLength(1));
    expect(find.text('Profile info updated successfully'), findsOneWidget);
  });
}
