import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:flutter_sixvalley_ecommerce/data/model/api_response.dart';
import 'package:flutter_sixvalley_ecommerce/features/auth/controllers/auth_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/cart/controllers/cart_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/cart/domain/models/cart_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/product/domain/models/product_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/product_details/controllers/product_details_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/product_details/domain/models/product_details_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/product_details/domain/services/product_details_service_interface.dart';
import 'package:flutter_sixvalley_ecommerce/features/product_details/widgets/cart_bottom_sheet_widget.dart';
import 'package:flutter_sixvalley_ecommerce/features/splash/controllers/splash_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/splash/domain/models/config_model.dart';
import 'package:flutter_sixvalley_ecommerce/localization/app_localization.dart';

class _Labels extends AppLocalization {
  _Labels(super.locale)
      : _values = jsonDecode(
            File('assets/language/${locale.languageCode}.json').readAsStringSync())
            as Map<String, dynamic>;
  final Map<String, dynamic> _values;
  @override
  String? translate(String? key) => _values[key]?.toString() ?? key;
}

class _LabelsDelegate extends LocalizationsDelegate<AppLocalization> {
  const _LabelsDelegate();
  @override
  bool isSupported(Locale locale) => true;
  @override
  Future<AppLocalization> load(Locale locale) =>
      SynchronousFuture(_Labels(locale));
  @override
  bool shouldReload(covariant LocalizationsDelegate<AppLocalization> old) => false;
}

class _FakeProductDetailsService extends Fake
    implements ProductDetailsServiceInterface {}

class _FakeCartController extends Fake
    with ChangeNotifier
    implements CartController {
  @override
  List<CartModel> get cartList => const [];
  @override
  bool get addToCartLoading => false;

  CartModelBody? lastAddedCart;

  @override
  Future<ApiResponseModel> addToCartAPI(
    CartModelBody cart,
    BuildContext context,
    List<ChoiceOptions> choices,
    List<int>? variationIndexes, {
    int buyNow = 0,
    int? shippingMethodExist,
    int? shippingMethodId,
  }) async {
    lastAddedCart = cart;
    return ApiResponseModel.withSuccess(Response(
      requestOptions: RequestOptions(path: '/cart/add'),
      statusCode: 200,
      data: {'status': 1},
    ));
  }
}

class _FakeAuth extends Fake with ChangeNotifier implements AuthController {
  @override
  bool isLoggedIn() => true;
}

class _FakeSplash extends Fake with ChangeNotifier implements SplashController {
  @override
  ConfigModel get configModel => ConfigModel(
        currencySymbolPosition: 'right',
        decimalPointSettings: 2,
      );
  @override
  CurrencyList get myCurrency =>
      CurrencyList(symbol: 'ج.م', exchangeRate: 1.0, code: 'EGP');
}

void main() {
  testWidgets(
      'CartBottomSheetWidget resolves matched Variation onto CartModelBody and disposes listener cleanly',
      (tester) async {
    final detailsController = ProductDetailsController(
      productDetailsServiceInterface: _FakeProductDetailsService(),
    );
    final cartController = _FakeCartController();
    addTearDown(detailsController.dispose);
    addTearDown(cartController.dispose);

    final product = ProductDetailsModel(
      id: 42,
      name: 'Surgical Gloves',
      productType: 'physical',
      unitPrice: 100,
      discount: 0,
      discountType: 'flat',
      currentStock: 10,
      minimumOrderQty: 1,
      colors: [ColorModel.fromJson({'name': 'Blue', 'code': '#0055FF'})],
      choiceOptions: [
        ChoiceOptions(name: 'choice_1', title: 'Size', options: ['Large']),
      ],
      variation: [
        Variation(type: 'Blue-Large', price: 150, sku: 'GLV-BL-L', qty: 7),
      ],
      colorImagesFullUrl: const [],
      imagesFullUrl: const [],
    );

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<ProductDetailsController>.value(
              value: detailsController),
          ChangeNotifierProvider<CartController>.value(value: cartController),
          ChangeNotifierProvider<AuthController>.value(value: _FakeAuth()),
          ChangeNotifierProvider<SplashController>.value(value: _FakeSplash()),
        ],
        child: MaterialApp(
          locale: const Locale('ar'),
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: const [
            _LabelsDelegate(),
            ...GlobalMaterialLocalizations.delegates,
          ],
          home: Scaffold(body: CartBottomSheetWidget(product: product)),
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);

    await tester.tap(find.byType(FilledButton));
    await tester.pump();

    expect(cartController.lastAddedCart, isNotNull);
    expect(cartController.lastAddedCart!.variation, isNotNull);
    expect(cartController.lastAddedCart!.variation!.type, 'Blue-Large');
    expect(cartController.lastAddedCart!.variation!.price, 150);
    expect(cartController.lastAddedCart!.variation!.qty, 7);

    // Unmounting removes listener cleanly without deactivated ancestor error.
    await tester.pumpWidget(const SizedBox());
    expect(tester.takeException(), isNull);
  });
}
