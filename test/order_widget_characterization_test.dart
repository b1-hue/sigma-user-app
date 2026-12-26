import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_sixvalley_ecommerce/common/basewidget/custom_asset_image_widget.dart';
import 'package:flutter_sixvalley_ecommerce/features/order/domain/models/order_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/order/widgets/order_widget.dart';
import 'package:flutter_sixvalley_ecommerce/features/splash/controllers/splash_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/splash/domain/models/config_model.dart';
import 'package:flutter_sixvalley_ecommerce/helper/date_converter.dart';
import 'package:flutter_sixvalley_ecommerce/helper/price_converter.dart';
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

Widget _app(Orders order) {
  return ChangeNotifierProvider<SplashController>.value(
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
}

Orders _baseOrder() => Orders()
  ..id = 55
  ..createdAt = '2026-10-05T10:00:00'
  ..orderStatus = 'pending'
  ..orderDetailsCount = 3
  ..sellerIs = 'seller';

void main() {
  testWidgets('POS order total uses details price*qty + tax - discount + shipping - order discount - extra discount',
      (tester) async {
    final order = _baseOrder()
      ..orderType = 'POS'
      ..details = [
        Details(price: 100, qty: 2, discount: 10),
        Details(price: 50, qty: 1, discount: 5),
      ]
      ..totalTaxAmount = 20
      ..shippingCost = 30
      ..discountAmount = 10
      ..extraDiscount = 10
      ..extraDiscountType = 'percent'
      ..orderAmount = 9999;
    await tester.pumpWidget(_app(order));
    await tester.pumpAndSettle();

    // itemsPrice=250, discount=15, eeDiscount=25, subTotal=255, orderAmount=250.
    expect(find.text(PriceConverter.withSymbol('250.00', 'EGP', true)),
        findsOneWidget);
    expect(find.text(PriceConverter.withSymbol('9,999.00', 'EGP', true)),
        findsNothing);
    expect(find.text('Order #55'), findsOneWidget);
    expect(find.text('3 '), findsOneWidget);
    expect(find.text('Products'), findsOneWidget);
    expect(
        find.text(DateConverter.localDateToIsoStringAMPMOrder(
            DateTime.parse('2026-10-05T10:00:00'))),
        findsOneWidget);
  });

  testWidgets('POS fixed extra discount and empty details keep the documented formula',
      (tester) async {
    final order = _baseOrder()
      ..orderType = 'POS'
      ..details = null
      ..extraDiscount = 40
      ..extraDiscountType = 'amount'
      ..orderAmount = 111;
    await tester.pumpWidget(_app(order));
    await tester.pumpAndSettle();
    // No details: itemsPrice=0, tax=0, discount=0, shipping=0, orderDiscount=0,
    // eeDiscount stays 0 -> orderAmount 0.
    expect(find.text(PriceConverter.withSymbol('0.00', 'EGP', true)),
        findsOneWidget);

    final fixed = _baseOrder()
      ..orderType = 'POS'
      ..details = [Details(price: 80, qty: 2, discount: 10)]
      ..totalTaxAmount = 5
      ..shippingCost = 15
      ..discountAmount = 5
      ..extraDiscount = 30
      ..extraDiscountType = 'amount'
      ..orderAmount = 111;
    await tester.pumpWidget(_app(fixed));
    await tester.pumpAndSettle();
    // itemsPrice=160, discount=10, tax=5, subTotal=155, +15 -5 -30 = 135.
    expect(find.text(PriceConverter.withSymbol('135.00', 'EGP', true)),
        findsOneWidget);
  });

  testWidgets('non-POS orders show orderAmount and status labels honour server and fallbacks',
      (tester) async {
    final order = _baseOrder()
      ..orderAmount = 1234.5
      ..orderStatus = 'delivered'
      ..customerStatusLabel = 'Custom label';
    await tester.pumpWidget(_app(order));
    await tester.pumpAndSettle();
    expect(find.text(PriceConverter.withSymbol('1,234.50', 'EGP', true)),
        findsOneWidget);
    expect(find.text('Custom label'), findsOneWidget);

    final pending = _baseOrder()
      ..orderType = 'POS'
      ..orderStatus = 'pending'
      ..orderAmount = 50;
    await tester.pumpWidget(_app(pending));
    await tester.pumpAndSettle();
    expect(find.text('Active orders'), findsOneWidget);

    final preparing = _baseOrder()
      ..orderStatus = 'pending'
      ..customerFulfillmentStatus = 'preparing';
    await tester.pumpWidget(_app(preparing));
    await tester.pumpAndSettle();
    expect(find.text('قيد التجهيز'), findsOneWidget);

    final delivered = _baseOrder()..orderStatus = 'delivered';
    await tester.pumpWidget(_app(delivered));
    await tester.pumpAndSettle();
    expect(find.text('Delivered'), findsOneWidget);
  });

  testWidgets('edited orders show the edited badge and due amount tooltip icon',
      (tester) async {
    final order = _baseOrder()
      ..editedStatus = 1
      ..editDueAmount = 12.5
      ..editReturnAmount = 0
      ..orderAmount = 100;
    await tester.pumpWidget(_app(order));
    await tester.pumpAndSettle();
    expect(find.text('(Edited)'), findsOneWidget);
    expect(find.byType(CustomAssetImageWidget), findsOneWidget);

    final returned = _baseOrder()
      ..editedStatus = 1
      ..editDueAmount = 0
      ..editReturnAmount = 7
      ..orderAmount = 100;
    await tester.pumpWidget(_app(returned));
    await tester.pumpAndSettle();
    expect(find.text('(Edited)'), findsOneWidget);
    expect(find.byType(CustomAssetImageWidget), findsOneWidget);

    final plain = _baseOrder()..orderAmount = 100;
    await tester.pumpWidget(_app(plain));
    await tester.pumpAndSettle();
    expect(find.text('(Edited)'), findsNothing);
    expect(find.byType(CustomAssetImageWidget), findsNothing);
  });
}
