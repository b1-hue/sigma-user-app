import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:flutter_sixvalley_ecommerce/common/basewidget/custom_image_widget.dart';
import 'package:flutter_sixvalley_ecommerce/data/model/api_response.dart';
import 'package:flutter_sixvalley_ecommerce/data/model/image_full_url.dart';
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
  List<CartModel> cartList = [];
  @override
  bool addToCartLoading = false;

  CartModelBody? lastAddedCart;
  int? lastBuyNow;
  List<ChoiceOptions>? lastChoices;
  List<int>? lastVariationIndexes;
  int? lastRestockBuyNow;
  String? lastRestockVariationType;
  int addToCartCalls = 0;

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
    addToCartCalls++;
    lastAddedCart = cart;
    lastBuyNow = buyNow;
    lastChoices = choices;
    lastVariationIndexes = variationIndexes;
    return ApiResponseModel.withSuccess(Response(
      requestOptions: RequestOptions(path: '/cart/add'),
      statusCode: 200,
      data: {'status': 1},
    ));
  }

  @override
  Future<ApiResponseModel> restockRequest(
    CartModelBody cart,
    BuildContext context,
    List<ChoiceOptions> choices,
    List<int>? variationIndexes, {
    int buyNow = 0,
    int? shippingMethodExist,
    int? shippingMethodId,
    String? variationType,
  }) async {
    lastAddedCart = cart;
    lastRestockBuyNow = buyNow;
    lastRestockVariationType = variationType;
    return ApiResponseModel.withSuccess(Response(
      requestOptions: RequestOptions(path: '/restock'),
      statusCode: 200,
      data: {'status': 1},
    ));
  }
}

class _FakeAuth extends Fake with ChangeNotifier implements AuthController {
  _FakeAuth({this.loggedIn = true});
  bool loggedIn;
  @override
  bool isLoggedIn() => loggedIn;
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

ProductDetailsModel _product({
  String? productType = 'physical',
  double unitPrice = 100,
  double? discount = 0,
  String discountType = 'flat',
  int? currentStock = 10,
  int minimumOrderQty = 1,
  List<ColorModel>? colors,
  List<ChoiceOptions>? choiceOptions,
  List<Variation>? variation,
  List<ColorImagesFullUrl>? colorImagesFullUrl,
  List<ImageFullUrl>? imagesFullUrl,
  int? isRestockRequested,
  ClearanceSale? clearanceSale,
}) {
  return ProductDetailsModel(
    id: 42,
    name: 'Surgical Gloves',
    productType: productType,
    unitPrice: unitPrice,
    discount: discount,
    discountType: discountType,
    currentStock: currentStock,
    minimumOrderQty: minimumOrderQty,
    colors: colors,
    choiceOptions: choiceOptions ?? const [],
    variation: variation,
    colorImagesFullUrl: colorImagesFullUrl ?? const [],
    imagesFullUrl: imagesFullUrl ?? const [],
    isRestockRequested: isRestockRequested,
    clearanceSale: clearanceSale,
  );
}

CartModel _cartItem({int productId = 42, int quantity = 3}) {
  return CartModel.fromJson({
    'id': 1,
    'product_id': productId,
    'name': 'Surgical Gloves',
    'seller': 'Admin',
    'thumbnail': '',
    'seller_id': 1,
    'seller_is': 'admin',
    'image': '',
    'price': 100.0,
    'discounted_price': 100.0,
    'quantity': quantity,
    'max_quantity': 10,
    'variant': '',
    'color': '',
    'discount': 0,
    'discount_type': 'flat',
    'tax': 0,
    'tax_model': 'exclude',
    'tax_type': 'flat',
    'shipping_cost': 0,
    'product_type': 'physical',
    'slug': 'gloves',
  });
}

Widget _wrap(
  Widget child, {
  required ProductDetailsController details,
  required _FakeCartController cart,
  _FakeAuth? auth,
  Locale locale = const Locale('en'),
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<ProductDetailsController>.value(value: details),
      ChangeNotifierProvider<CartController>.value(value: cart),
      ChangeNotifierProvider<AuthController>.value(value: auth ?? _FakeAuth()),
      ChangeNotifierProvider<SplashController>.value(value: _FakeSplash()),
    ],
    child: MaterialApp(
      locale: locale,
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: const [
        _LabelsDelegate(),
        ...GlobalMaterialLocalizations.delegates,
      ],
      home: Scaffold(body: child),
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> prepareView(WidgetTester tester) async {
    tester.view.physicalSize = const Size(500, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  }

  ProductDetailsController detailsController() => ProductDetailsController(
        productDetailsServiceInterface: _FakeProductDetailsService(),
      );

  testWidgets('summary renders price with discount, stock badge, total and actions',
      (tester) async {
    await prepareView(tester);
    final details = detailsController();
    final cart = _FakeCartController();
    addTearDown(details.dispose);
    addTearDown(cart.dispose);

    final product = _product(
      unitPrice: 200,
      discount: 10,
      discountType: 'percent',
      currentStock: 5,
      colors: [ColorModel.fromJson({'name': 'Blue', 'code': '#0055FF'})],
      choiceOptions: [
        ChoiceOptions(name: 'choice_1', title: 'Size', options: ['Large']),
      ],
      variation: [
        Variation(type: 'Blue-Large', price: 150, sku: 'GLV-BL-L', qty: 7),
      ],
    );

    await tester.pumpWidget(
        _wrap(CartBottomSheetWidget(product: product), details: details, cart: cart));
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.text('Surgical Gloves'), findsOneWidget);
    expect(find.text('\u2066135.00\u00A0EGP\u2069'), findsNWidgets(2));
    expect(find.text('\u2066150.00\u00A0EGP\u2069'), findsOneWidget);
    expect(find.text('In stock \u00b7 \u20667\u2069'), findsOneWidget);
    expect(find.text('Quantity'), findsOneWidget);
    expect(find.text('Total Price'), findsOneWidget);
    expect(find.text('Add to cart'), findsOneWidget);
    expect(find.text('Buy now'), findsOneWidget);
    expect(find.text('Update Cart'), findsNothing);
  });

  testWidgets('add to cart sends selected color, variant, quantity and uses color image',
      (tester) async {
    await prepareView(tester);
    final details = detailsController();
    final cart = _FakeCartController();
    addTearDown(details.dispose);
    addTearDown(cart.dispose);

    final product = _product(
      minimumOrderQty: 2,
      currentStock: 10,
      colors: [ColorModel.fromJson({'name': 'Blue', 'code': '#0055FF'})],
      imagesFullUrl: [ImageFullUrl(path: 'https://example.test/main.png')],
      colorImagesFullUrl: [
        ColorImagesFullUrl(
          color: '0055FF',
          imageName: ImageFullUrl(path: 'https://example.test/blue.png'),
        ),
      ],
    );

    await tester.pumpWidget(
        _wrap(CartBottomSheetWidget(product: product), details: details, cart: cart));
    await tester.pump();

    final image = tester.widget<CustomImageWidget>(
        find.byType(CustomImageWidget).first);
    expect(image.image, 'https://example.test/blue.png');

    await tester.tap(find.widgetWithText(FilledButton, 'Add to cart'));
    await tester.pump();

    expect(cart.addToCartCalls, 1);
    expect(cart.lastBuyNow, 0);
    expect(cart.lastAddedCart, isNotNull);
    expect(cart.lastAddedCart!.productId, 42);
    expect(cart.lastAddedCart!.variant, 'Blue');
    expect(cart.lastAddedCart!.color, '#0055FF');
    expect(cart.lastAddedCart!.variation, isNull);
    expect(cart.lastAddedCart!.quantity, 2);
    expect(cart.lastAddedCart!.variantKey, isNull);
    expect(cart.lastChoices, isEmpty);
    expect(cart.lastVariationIndexes, [0]);
  });

  testWidgets('existing cart quantity syncs once and switches to update cart',
      (tester) async {
    await prepareView(tester);
    final details = detailsController();
    final cart = _FakeCartController()..cartList = [_cartItem(quantity: 3)];
    addTearDown(details.dispose);
    addTearDown(cart.dispose);

    final product = _product(currentStock: 10, minimumOrderQty: 1);
    await tester.pumpWidget(
        _wrap(CartBottomSheetWidget(product: product), details: details, cart: cart));
    await tester.pump();
    await tester.pump();

    expect(details.quantity, 3);
    expect(find.text('Update Cart'), findsOneWidget);
    expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text, '3');

    await tester.tap(find.byIcon(Icons.add));
    await tester.pump();
    expect(details.quantity, 4);

    await tester.tap(find.widgetWithText(FilledButton, 'Update Cart'));
    await tester.pump();
    expect(cart.lastAddedCart!.quantity, 4);
  });

  testWidgets('quantity text field clamps below minimum and accepts valid quantity',
      (tester) async {
    await prepareView(tester);
    final details = detailsController();
    final cart = _FakeCartController();
    addTearDown(details.dispose);
    addTearDown(cart.dispose);

    final product = _product(currentStock: 10, minimumOrderQty: 2);
    await tester.pumpWidget(
        _wrap(CartBottomSheetWidget(product: product), details: details, cart: cart));
    await tester.pump();

    expect(details.quantity, 2);
    await tester.enterText(find.byType(TextField), '1');
    await tester.pump();
    expect(details.quantity, 2);
    expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text, '2');

    await tester.enterText(find.byType(TextField), '5');
    await tester.pump();
    expect(details.quantity, 5);
    expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text, '5');
    expect(find.text('\u2066500.00\u00A0EGP\u2069'), findsOneWidget);
  });

  testWidgets('decrement respects minimum order quantity and increment updates quantity',
      (tester) async {
    await prepareView(tester);
    final details = detailsController();
    final cart = _FakeCartController();
    addTearDown(details.dispose);
    addTearDown(cart.dispose);

    final product = _product(currentStock: 5, minimumOrderQty: 2);
    await tester.pumpWidget(
        _wrap(CartBottomSheetWidget(product: product), details: details, cart: cart));
    await tester.pump();

    await tester.tap(find.byIcon(Icons.add));
    await tester.pump();
    expect(details.quantity, 3);

    await tester.tap(find.byIcon(Icons.remove));
    await tester.pump();
    expect(details.quantity, 2);

    await tester.tap(find.byIcon(Icons.remove));
    await tester.pump();
    expect(details.quantity, 2);
    expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text, '2');
  });

  testWidgets('loading state disables add to cart and buy now buttons',
      (tester) async {
    await prepareView(tester);
    final details = detailsController();
    final cart = _FakeCartController()..addToCartLoading = true;
    addTearDown(details.dispose);
    addTearDown(cart.dispose);

    await tester.pumpWidget(_wrap(CartBottomSheetWidget(product: _product()),
        details: details, cart: cart));
    await tester.pump();

    expect(tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNull);
    expect(tester.widget<OutlinedButton>(find.byType(OutlinedButton)).onPressed,
        isNull);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('out of stock physical product requests restock when signed in',
      (tester) async {
    await prepareView(tester);
    final details = detailsController();
    final cart = _FakeCartController();
    addTearDown(details.dispose);
    addTearDown(cart.dispose);

    final product = _product(
      currentStock: 0,
      minimumOrderQty: 1,
      isRestockRequested: 0,
    );
    await tester.pumpWidget(_wrap(
      CartBottomSheetWidget(product: product),
      details: details,
      cart: cart,
      auth: _FakeAuth(loggedIn: true),
    ));
    await tester.pump();

    expect(find.text('Request Restock'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Add to cart'), findsNothing);

    await tester.tap(find.text('Request Restock'));
    await tester.pump();
    expect(cart.lastAddedCart, isNotNull);
    expect(cart.lastAddedCart!.productId, 42);
    expect(cart.lastRestockVariationType, '');
    expect(cart.lastRestockBuyNow, 0);
  });

  testWidgets('already requested restock shows disabled request sent',
      (tester) async {
    await prepareView(tester);
    final details = detailsController();
    final cart = _FakeCartController();
    addTearDown(details.dispose);
    addTearDown(cart.dispose);

    final product = _product(
      currentStock: 0,
      minimumOrderQty: 1,
      isRestockRequested: 1,
    );
    await tester.pumpWidget(_wrap(
      CartBottomSheetWidget(product: product),
      details: details,
      cart: cart,
      auth: _FakeAuth(loggedIn: true),
    ));
    await tester.pump();

    expect(find.text('Request sent'), findsOneWidget);
    await tester.tap(find.text('Request sent'));
    await tester.pump();
    expect(cart.lastAddedCart, isNull);
  });

  testWidgets('digital product hides stock badge and keeps cart actions',
      (tester) async {
    await prepareView(tester);
    final details = detailsController();
    final cart = _FakeCartController();
    addTearDown(details.dispose);
    addTearDown(cart.dispose);

    final product = _product(productType: 'digital', currentStock: 10);
    await tester.pumpWidget(
        _wrap(CartBottomSheetWidget(product: product), details: details, cart: cart));
    await tester.pump();

    expect(find.textContaining('In stock'), findsNothing);
    expect(find.textContaining('Out of stock'), findsNothing);
    expect(find.text('Add to cart'), findsOneWidget);
    expect(find.text('Buy now'), findsOneWidget);
  });

  testWidgets('arabic layout shows arabic stock badge', (tester) async {
    await prepareView(tester);
    final details = detailsController();
    final cart = _FakeCartController();
    addTearDown(details.dispose);
    addTearDown(cart.dispose);

    final product = _product(
      currentStock: 5,
      colors: [ColorModel.fromJson({'name': 'Blue', 'code': '#0055FF'})],
      choiceOptions: [
        ChoiceOptions(name: 'choice_1', title: 'Size', options: ['Large']),
      ],
      variation: [
        Variation(type: 'Blue-Large', price: 100, sku: 'GLV-BL-L', qty: 7),
      ],
    );
    await tester.pumpWidget(_wrap(
      CartBottomSheetWidget(product: product),
      details: details,
      cart: cart,
      locale: const Locale('ar'),
    ));
    await tester.pump();

    expect(find.text('متوفر · \u20667\u2069'), findsOneWidget);
  });

  testWidgets('regression: clearance discount type applies to both range bounds',
      (tester) async {
    await prepareView(tester);
    final details = detailsController();
    final cart = _FakeCartController();
    addTearDown(details.dispose);
    addTearDown(cart.dispose);

    final product = _product(
      unitPrice: 200,
      discount: 10,
      discountType: 'percent',
      currentStock: 10,
      variation: [
        Variation(type: '', price: 100, sku: 'A', qty: 5),
        Variation(type: 'other', price: 200, sku: 'B', qty: 5),
      ],
      clearanceSale: ClearanceSale(discountType: 'amount', discountAmount: 20),
    );
    await tester.pumpWidget(
        _wrap(CartBottomSheetWidget(product: product), details: details, cart: cart));
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.textContaining('80.00'), findsWidgets);
    expect(find.textContaining('180.00'), findsOneWidget);
    expect(find.textContaining('160.00'), findsNothing);
  });

  testWidgets('regression: digital decrement at minimum does not increment quantity',
      (tester) async {
    await prepareView(tester);
    final details = detailsController();
    final cart = _FakeCartController();
    addTearDown(details.dispose);
    addTearDown(cart.dispose);

    final product =
        _product(productType: 'digital', currentStock: 10, minimumOrderQty: 1);
    await tester.pumpWidget(
        _wrap(CartBottomSheetWidget(product: product), details: details, cart: cart));
    await tester.pump();

    expect(details.quantity, 1);
    await tester.tap(find.byIcon(Icons.remove));
    await tester.pump();
    expect(details.quantity, 1);
  });

  testWidgets('regression: null current stock does not crash quantity controls',
      (tester) async {
    await prepareView(tester);
    final details = detailsController();
    final cart = _FakeCartController();
    addTearDown(details.dispose);
    addTearDown(cart.dispose);

    final product = _product(currentStock: null, minimumOrderQty: 1);
    await tester.pumpWidget(
        _wrap(CartBottomSheetWidget(product: product), details: details, cart: cart));
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.text('Quantity'), findsOneWidget);
    expect(find.byIcon(Icons.add), findsOneWidget);
  });
}
