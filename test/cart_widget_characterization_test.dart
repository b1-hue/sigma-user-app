import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_sixvalley_ecommerce/data/model/api_response.dart';
import 'package:flutter_sixvalley_ecommerce/theme/sigma_icons.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_sixvalley_ecommerce/features/cart/controllers/cart_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/cart/domain/models/cart_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/cart/widgets/cart_widget.dart';
import 'package:flutter_sixvalley_ecommerce/features/product/domain/models/seller_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/splash/controllers/splash_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/splash/domain/models/config_model.dart';
import 'package:flutter_sixvalley_ecommerce/helper/price_converter.dart';
import 'package:flutter_sixvalley_ecommerce/localization/app_localization.dart';
import 'package:flutter_sixvalley_ecommerce/theme/sigma_care_tokens.dart';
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

class _FakeCart extends Fake with ChangeNotifier implements CartController {
  final updates = <List<Object?>>[];
  final removes = <List<Object?>>[];

  @override
  Future<ApiResponseModel> updateCartProductQuantity(
      int? key, int quantity, BuildContext context, bool increment, int index) async {
    updates.add([key, quantity, increment, index]);
    return ApiResponseModel.withSuccess(Response(
      requestOptions: RequestOptions(path: '/cart/update'),
      statusCode: 200,
      data: const {},
    ));
  }

  @override
  Future<void> removeFromCartAPI(int? key, int index) async {
    removes.add([key, index]);
  }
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

CartModel _cart({
  int quantity = 3,
  int minQty = 1,
  int stock = 10,
  String productType = 'physical',
  double price = 100,
  double discount = 10,
  int? isProductAvailable = 1,
  String? variant = 'Blue',
  bool tempClose = false,
  bool vacation = false,
  bool increment = false,
  bool decrement = false,
  bool isChecked = false,
}) {
  final model = CartModel.fromJson({
    'id': 7,
    'product_id': 42,
    'name': 'Surgical Gloves',
    'seller': 'Admin',
    'thumbnail': '',
    'seller_id': 1,
    'seller_is': 'admin',
    'image': '',
    'price': price,
    'discounted_price': price,
    'quantity': quantity,
    'max_quantity': 20,
    'variant': variant,
    'color': '',
    'discount': discount,
    'discount_type': 'amount',
    'tax': 0,
    'tax_model': 'exclude',
    'tax_type': 'flat',
    'shipping_cost': 0,
    'product_type': productType,
    'slug': 'gloves',
  });
  model.productInfo = ProductInfo(
      minimumOrderQty: minQty, totalCurrentStock: stock);
  model.shop = Shop(temporaryClose: tempClose, vacationStatus: vacation);
  model.isProductAvailable = isProductAvailable;
  model.increment = increment;
  model.decrement = decrement;
  model.isChecked = isChecked;
  return model;
}

Widget _app(Widget child, _FakeCart cart) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<CartController>.value(value: cart),
      ChangeNotifierProvider<SplashController>.value(value: _FakeSplash()),
    ],
    child: MaterialApp(
      locale: const Locale('en'),
      supportedLocales: const [Locale('en')],
      localizationsDelegates: const [
        _LabelsDelegate(),
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      home: Scaffold(body: SingleChildScrollView(child: child)),
    ),
  );
}

void main() {
  testWidgets('null cart renders an empty shrink widget', (tester) async {
    final cart = _FakeCart();
    await tester.pumpWidget(_app(
        const CartWidget(
            index: 0, fromCheckout: false, highLightColor: Colors.white, isValidate: false),
        cart));
    expect(
        find.descendant(
            of: find.byType(CartWidget), matching: find.byType(SizedBox)),
        findsOneWidget);
    expect(find.text('Surgical Gloves'), findsNothing);
  });

  testWidgets('line shows discounted price with struck original, variant, out of stock and min order error',
      (tester) async {
    final cart = _FakeCart();
    final model = _cart(
      quantity: 1,
      minQty: 2,
      stock: 0,
      isChecked: true,
    );
    await tester.pumpWidget(_app(
        CartWidget(
            cartModel: model,
            index: 2,
            fromCheckout: false,
            highLightColor: Colors.white,
            isValidate: true),
        cart));
    await tester.pumpAndSettle();

    expect(find.text('Surgical Gloves'), findsOneWidget);
    expect(find.text('Blue'), findsOneWidget);
    expect(find.text('Out of Stock'), findsOneWidget);
    expect(find.text('Minimum order quantity'), findsOneWidget);
    expect(find.text(PriceConverter.withSymbol('90.00', 'EGP', true)),
        findsOneWidget);
    expect(find.text(PriceConverter.withSymbol('100.00', 'EGP', true)),
        findsOneWidget);
    final hasDangerBorder = tester.widgetList<Container>(find.byType(Container)).any(
        (c) =>
            c.decoration is BoxDecoration &&
            (c.decoration as BoxDecoration).border is Border &&
            ((c.decoration as BoxDecoration).border as Border).top.color ==
                SigmaCare.danger);
    expect(hasDangerBorder, isTrue);
    // Min quantity disables decrement at quantity 1.
    await tester.tap(find.byIcon(SigmaIcons.dashLg));
    await tester.pump();
    expect(cart.updates, isEmpty);
  });

  testWidgets('quantity buttons call controller with increment flag and respect stock limits',
      (tester) async {
    final cart = _FakeCart();
    final model = _cart(quantity: 3, minQty: 2, stock: 4);
    await tester.pumpWidget(_app(
        CartWidget(
            cartModel: model,
            index: 5,
            fromCheckout: false,
            highLightColor: Colors.white,
            isValidate: false),
        cart));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(SigmaIcons.plusLg));
    await tester.pump();
    expect(cart.updates.last, [7, 4, true, 5]);

    await tester.tap(find.byIcon(SigmaIcons.dashLg));
    await tester.pump();
    expect(cart.updates.last, [7, 2, false, 5]);

    // At max stock the increment shows a snackbar instead of calling the controller.
    cart.updates.clear();
    model.quantity = 4;
    await tester.pumpWidget(_app(
        CartWidget(
            cartModel: model,
            index: 5,
            fromCheckout: false,
            highLightColor: Colors.white,
            isValidate: false),
        cart));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(SigmaIcons.plusLg));
    await tester.pump();
    expect(cart.updates, isEmpty);
    expect(find.text('Out of Stock'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
  });

  testWidgets('digital products can increment past stock and busy state shows a spinner',
      (tester) async {
    final cart = _FakeCart();
    final model = _cart(quantity: 4, stock: 4, productType: 'digital');
    await tester.pumpWidget(_app(
        CartWidget(
            cartModel: model,
            index: 0,
            fromCheckout: false,
            highLightColor: Colors.white,
            isValidate: false),
        cart));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(SigmaIcons.plusLg));
    await tester.pump();
    expect(cart.updates.last, [7, 5, true, 0]);

    model.increment = true;
    await tester.pumpWidget(_app(
        CartWidget(
            cartModel: model,
            index: 0,
            fromCheckout: false,
            highLightColor: Colors.white,
            isValidate: false),
        cart));
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.byIcon(SigmaIcons.plusLg), findsNothing);
    expect(find.byIcon(SigmaIcons.dashLg), findsOneWidget);
  });

  testWidgets('delete button removes the cart line and closed shop mutes the title',
      (tester) async {
    final cart = _FakeCart();
    final model = _cart(tempClose: true, isProductAvailable: 0);
    await tester.pumpWidget(_app(
        CartWidget(
            cartModel: model,
            index: 3,
            fromCheckout: false,
            highLightColor: Colors.white,
            isValidate: false),
        cart));
    await tester.pumpAndSettle();

    final title = tester.widget<Text>(find.text('Surgical Gloves'));
    expect(title.style?.color, SigmaCare.muted);
    expect(find.text('Not available'), findsOneWidget);

    await tester.tap(find.text('Delete'));
    await tester.pump();
    expect(cart.removes, [
      [7, 3]
    ]);
  });
}
