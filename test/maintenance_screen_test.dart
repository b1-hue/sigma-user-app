import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:flutter_sixvalley_ecommerce/features/maintenance/maintenance_screen.dart';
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

class _MaintenanceSplash extends SplashController {
  _MaintenanceSplash(this._configModel) : super(splashServiceInterface: null);

  final ConfigModel? _configModel;
  int setContextCalls = 0;
  int removeContextCalls = 0;
  int initConfigCalls = 0;

  @override
  ConfigModel? get configModel => _configModel;

  @override
  void setMaintenanceContext(BuildContext context) {
    setContextCalls++;
  }

  @override
  void removeMaintenanceContext() {
    removeContextCalls++;
  }

  @override
  Future<bool> initConfig(
    BuildContext context,
    Function(ConfigModel? configModel)? onLocalDataReceived,
    Function(ConfigModel? configModel)? onApiDataReceived,
  ) async {
    initConfigCalls++;
    return false;
  }
}

ConfigModel _config({
  String? message,
  String? body,
  int? businessNumber,
  int? businessEmail,
  String? phone,
  String? email,
}) =>
    ConfigModel(
      companyPhone: phone,
      companyEmail: email,
      maintenanceModeData: MaintenanceMode(
        maintenanceStatus: 1,
        maintenanceMessages: MaintenanceMessages(
          businessNumber: businessNumber,
          businessEmail: businessEmail,
          maintenanceMessage: message,
          messageBody: body,
        ),
      ),
    );

Future<_MaintenanceSplash> _pumpMaintenance(
    WidgetTester tester, ConfigModel? config) async {
  final splash = _MaintenanceSplash(config);
  addTearDown(splash.dispose);
  final labels = _TestLabels(const Locale('en'));
  await tester.pumpWidget(ChangeNotifierProvider<SplashController>.value(
    value: splash,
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
      home: const MaintenanceScreen(),
    ),
  ));
  await tester.pumpAndSettle();
  return splash;
}

void main() {
  testWidgets('custom maintenance message, body and both contact channels render',
      (tester) async {
    final splash = await _pumpMaintenance(
      tester,
      _config(
        message: 'Custom title',
        body: 'Custom body',
        businessNumber: 1,
        businessEmail: 1,
        phone: '+201111111111',
        email: 'support@example.test',
      ),
    );

    expect(splash.setContextCalls, 1);
    expect(find.text('Custom title'), findsOneWidget);
    expect(find.text('Custom body'), findsOneWidget);
    expect(find.text('We are Working On Something Special!'), findsNothing);
    expect(find.textContaining('We apologize for any inconvenience'), findsNothing);
    expect(find.text('Any query? Feel free to call or mail Us'), findsOneWidget);
    expect(find.text('+201111111111'), findsOneWidget);
    expect(find.text('support@example.test'), findsOneWidget);
    expect(find.byType(Image), findsOneWidget);
  });

  testWidgets('contact taps launch tel and mailto links', (tester) async {
    final launched = <String>[];
    final messenger = tester.binding.defaultBinaryMessenger;
    const channel = MethodChannel('plugins.flutter.io/url_launcher');
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'launch' && call.arguments is Map) {
        launched.add('${(call.arguments as Map)['url']}');
      }
      return true;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    await _pumpMaintenance(
      tester,
      _config(
        message: 'Custom title',
        body: 'Custom body',
        businessNumber: 1,
        businessEmail: 1,
        phone: '+201111111111',
        email: 'support@example.test',
      ),
    );

    await tester.tap(find.text('+201111111111'));
    await tester.pump();
    await tester.tap(find.text('support@example.test'));
    await tester.pump();

    expect(launched, ['tel:+201111111111', 'mailto:support@example.test']);
  });

  testWidgets('null message and body fall back to the translated defaults',
      (tester) async {
    await _pumpMaintenance(
      tester,
      _config(message: null, body: null, businessNumber: 0, businessEmail: 0),
    );

    expect(find.text('We are Working On Something Special!'), findsOneWidget);
    expect(find.textContaining('We apologize for any inconvenience'), findsOneWidget);
    expect(find.text('Any query? Feel free to call or mail Us'), findsNothing);
  });

  testWidgets('empty maintenance messages show both defaults', (tester) async {
    await _pumpMaintenance(tester, _config(message: '', body: '', businessNumber: 0, businessEmail: 0));
    expect(find.text('We are Working On Something Special!'), findsOneWidget);
    expect(find.textContaining('We apologize for any inconvenience'), findsOneWidget);
  });

  testWidgets('custom message keeps the default body when body is null',
      (tester) async {
    await _pumpMaintenance(
      tester,
      _config(message: 'Custom title', body: null, businessNumber: 0, businessEmail: 0),
    );

    expect(find.text('Custom title'), findsOneWidget);
    expect(find.text('We are Working On Something Special!'), findsNothing);
    expect(find.textContaining('We apologize for any inconvenience'), findsOneWidget);
  });

  testWidgets('phone-only configuration hides the email row', (tester) async {
    await _pumpMaintenance(
      tester,
      _config(
        message: null,
        body: null,
        businessNumber: 1,
        businessEmail: 0,
        phone: '+201111111111',
        email: 'support@example.test',
      ),
    );

    expect(find.text('Any query? Feel free to call or mail Us'), findsOneWidget);
    expect(find.text('+201111111111'), findsOneWidget);
    expect(find.text('support@example.test'), findsNothing);
  });

  testWidgets('email-only configuration hides the phone row', (tester) async {
    await _pumpMaintenance(
      tester,
      _config(
        message: null,
        body: null,
        businessNumber: 0,
        businessEmail: 1,
        phone: '+201111111111',
        email: 'support@example.test',
      ),
    );

    expect(find.text('Any query? Feel free to call or mail Us'), findsOneWidget);
    expect(find.text('support@example.test'), findsOneWidget);
    expect(find.text('+201111111111'), findsNothing);
  });

  testWidgets('resuming the app rechecks the remote config', (tester) async {
    final splash = await _pumpMaintenance(
      tester,
      _config(message: 'Custom title', body: 'Custom body'),
    );
    expect(splash.initConfigCalls, 0);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();

    expect(splash.initConfigCalls, 1);
  });

  testWidgets(
      'regression: missing config renders maintenance defaults without crashing',
      (tester) async {
    await _pumpMaintenance(tester, null);
    expect(tester.takeException(), isNull);
    expect(find.text('We are Working On Something Special!'), findsOneWidget);
    expect(find.textContaining('We apologize for any inconvenience'), findsOneWidget);
    expect(find.text('Any query? Feel free to call or mail Us'), findsNothing);
  });
}
