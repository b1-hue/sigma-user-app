import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_sixvalley_ecommerce/features/order/domain/models/order_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/order/widgets/order_widget.dart';
import 'package:flutter_sixvalley_ecommerce/features/splash/controllers/splash_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/splash/domain/models/config_model.dart';
import 'package:flutter_sixvalley_ecommerce/helper/date_converter.dart';
import 'package:flutter_sixvalley_ecommerce/localization/app_localization.dart';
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

class _FakeSplash extends Fake with ChangeNotifier implements SplashController {
  @override
  ConfigModel get configModel => ConfigModel(
        currencyModel: 'single_currency',
        currencySymbolPosition: 'right',
        decimalPointSettings: 2,
      );
  @override
  CurrencyList get myCurrency =>
      CurrencyList(symbol: 'EGP', exchangeRate: 1.0, code: 'EGP');
  @override
  CurrencyList get usdCurrency =>
      CurrencyList(symbol: 'USD', exchangeRate: 1.0, code: 'USD');
}

Widget _app(Orders order) => ChangeNotifierProvider<SplashController>.value(
      value: _FakeSplash(),
      child: MaterialApp(
        theme: light(),
        locale: const Locale('en'),
        supportedLocales: const [Locale('en')],
        localizationsDelegates: const [
          _LabelsDelegate(),
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        home: Scaffold(body: OrderWidget(orderModel: order)),
      ),
    );

void main() {
  testWidgets('order card renders safely when createdAt is missing or malformed',
      (tester) async {
    final missing = Orders()
      ..id = 55
      ..createdAt = null
      ..orderStatus = 'pending'
      ..orderAmount = 100;
    await tester.pumpWidget(_app(missing));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Order #55'), findsOneWidget);

    final malformed = Orders()
      ..id = 56
      ..createdAt = 'not-a-date'
      ..orderStatus = 'pending'
      ..orderAmount = 100;
    await tester.pumpWidget(_app(malformed));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Order #56'), findsOneWidget);

    final valid = Orders()
      ..id = 57
      ..createdAt = '2026-10-05T10:00:00'
      ..orderStatus = 'pending'
      ..orderAmount = 100;
    await tester.pumpWidget(_app(valid));
    await tester.pumpAndSettle();
    expect(
        find.text(DateConverter.localDateToIsoStringAMPMOrder(
            DateTime.parse('2026-10-05T10:00:00'))),
        findsOneWidget);
  });
}
