import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:flutter_sixvalley_ecommerce/common/basewidget/custom_asset_image_widget.dart';
import 'package:flutter_sixvalley_ecommerce/common/basewidget/discount_tag_widget.dart';
import 'package:flutter_sixvalley_ecommerce/features/product/domain/models/product_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/splash/controllers/splash_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/splash/domain/models/config_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/wishlist/controllers/wishlist_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/wishlist/domain/models/wishlist_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/wishlist/widgets/remove_from_wishlist_bottom_sheet_widget.dart';
import 'package:flutter_sixvalley_ecommerce/features/wishlist/widgets/wishlist_widget.dart';
import 'package:flutter_sixvalley_ecommerce/helper/price_converter.dart';
import 'package:flutter_sixvalley_ecommerce/localization/app_localization.dart';
import 'package:flutter_sixvalley_ecommerce/localization/controllers/localization_controller.dart';
import 'package:flutter_sixvalley_ecommerce/main.dart' show navigatorKey;
import 'package:flutter_sixvalley_ecommerce/utill/images.dart';

class _TestLabels extends AppLocalization {
  _TestLabels(super.locale)
      : _values = jsonDecode(
            File('assets/language/${locale.languageCode}.json').readAsStringSync())
            as Map<String, dynamic>;
  final Map<String, dynamic> _values;
  @override
  String? translate(String? key) => _values[key]?.toString() ?? key;
}

class _TestLabelsDelegate extends LocalizationsDelegate<AppLocalization> {
  const _TestLabelsDelegate();
  @override
  bool isSupported(Locale locale) => true;
  @override
  Future<AppLocalization> load(Locale locale) =>
      SynchronousFuture(_TestLabels(locale));
  @override
  bool shouldReload(covariant LocalizationsDelegate<AppLocalization> old) => false;
}

class _FakeSplash extends Fake with ChangeNotifier implements SplashController {
  @override
  ConfigModel? get configModel => ConfigModel(
        currencyModel: 'single_currency',
        currencySymbolPosition: 'right',
        decimalPointSettings: 2,
      );
  @override
  CurrencyList? get myCurrency =>
      CurrencyList(symbol: 'EGP', exchangeRate: 1.0, code: 'EGP');
  @override
  CurrencyList? get usdCurrency =>
      CurrencyList(symbol: 'USD', exchangeRate: 1.0, code: 'USD');
}

class _FakeLocalization extends Fake
    with ChangeNotifier
    implements LocalizationController {
  @override
  bool get isLtr => true;
}

class _FakeWishList extends Fake with ChangeNotifier implements WishListController {
  final List<(int?, int?)> removed = [];
  @override
  void removeWishList(int? productID, {int? index}) {
    removed.add((productID, index));
  }
}

Product _product({
  int? id = 7,
  String? name = 'Panadol',
  String? slug = 'panadol',
  double? unitPrice = 100,
  double? discount,
  String? discountType,
  int? currentStock = 5,
  int? reviewCount = 12,
  String? reviewsAvgRating = '4.5',
  ClearanceSale? clearanceSale,
}) {
  final product = Product(
    id: id,
    name: name,
    slug: slug,
    unitPrice: unitPrice,
    discount: discount,
    discountType: discountType,
    currentStock: currentStock,
    reviewCount: reviewCount,
    reviewsAvgRating: reviewsAvgRating,
  );
  product.clearanceSale = clearanceSale;
  return product;
}

WishlistModel _wishlist(Product? product) =>
    WishlistModel(id: 1, productId: product?.id, productFullInfo: product);

Widget _providers({
  required Widget child,
  _FakeWishList? wishList,
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<SplashController>.value(value: _FakeSplash()),
      ChangeNotifierProvider<LocalizationController>.value(
          value: _FakeLocalization()),
      ChangeNotifierProvider<WishListController>.value(
          value: wishList ?? _FakeWishList()),
    ],
    child: child,
  );
}

Widget _wrap(Widget child, {_FakeWishList? wishList}) {
  return _providers(
    wishList: wishList,
    child: MaterialApp(
      navigatorKey: navigatorKey,
      locale: const Locale('en'),
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: const [
        _TestLabelsDelegate(),
        ...GlobalMaterialLocalizations.delegates,
      ],
      home: Scaffold(body: child),
    ),
  );
}

Widget _wrapRouter(Widget child) {
  final router = GoRouter(
    navigatorKey: navigatorKey,
    initialLocation: '/',
    routes: [
      GoRoute(
          path: '/',
          builder: (_, __) => Scaffold(body: child)),
      GoRoute(
        path: '/:page',
        builder: (_, state) => Scaffold(
          body: Text('ROUTE:${state.uri}'),
        ),
      ),
    ],
  );
  addTearDown(router.dispose);
  return _providers(
    child: MaterialApp.router(
      routerConfig: router,
      locale: const Locale('en'),
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: const [
        _TestLabelsDelegate(),
        ...GlobalMaterialLocalizations.delegates,
      ],
    ),
  );
}

void main() {
  testWidgets('regular wishlist product shows name, price, rating and cart action',
      (tester) async {
    await tester.pumpWidget(_wrap(
        WishListWidget(wishlistModel: _wishlist(_product()), index: 0)));
    await tester.pump();

    expect(find.text('Panadol'), findsOneWidget);
    expect(find.text(PriceConverter.withSymbol('100.00', 'EGP', true)),
        findsOneWidget);
    expect(find.byIcon(Icons.star_rate_rounded), findsOneWidget);
    expect(find.text('4.5'), findsOneWidget);
    expect(find.text('(12)'), findsOneWidget);
    expect(find.text('Stock Out'), findsNothing);
    expect(find.byType(DiscountTagWidget), findsNothing);
    expect(find.byIcon(Icons.shopping_cart), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('discount product shows tag, old price and stock-out overlay',
      (tester) async {
    await tester.pumpWidget(_wrap(WishListWidget(
      wishlistModel: _wishlist(_product(
        discount: 20,
        discountType: 'percent',
        currentStock: 0,
        reviewsAvgRating: null,
      )),
      index: 0,
    )));
    await tester.pump();

    expect(find.byType(DiscountTagWidget), findsOneWidget);
    expect(find.text('-20.00 %'), findsOneWidget);
    expect(find.text(PriceConverter.withSymbol('100.00', 'EGP', true)),
        findsOneWidget);
    expect(find.text(PriceConverter.withSymbol('80.00', 'EGP', true)),
        findsOneWidget);
    expect(find.text('Stock Out'), findsOneWidget);
    expect(find.byIcon(Icons.star_rate_rounded), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('clearance sale discount overrides product discount in price',
      (tester) async {
    final product = _product(
      discount: 10,
      discountType: 'percent',
      clearanceSale: ClearanceSale(
        discountType: 'amount',
        discountAmount: 25,
      ),
    );
    await tester.pumpWidget(_wrap(
        WishListWidget(wishlistModel: _wishlist(product), index: 0)));
    await tester.pump();

    expect(find.byType(DiscountTagWidget), findsOneWidget);
    expect(find.text(PriceConverter.withSymbol('75.00', 'EGP', true)),
        findsOneWidget);
    expect(find.text(PriceConverter.withSymbol('100.00', 'EGP', true)),
        findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tapping the card navigates to product details with wishlist flag',
      (tester) async {
    await tester.pumpWidget(_wrapRouter(
        WishListWidget(wishlistModel: _wishlist(_product()), index: 2)));
    await tester.pump();

    await tester.tap(find.text('Panadol'));
    await tester.pumpAndSettle();

    expect(
        find.text(
            'ROUTE:/product-details?id=7&slug=panadol&isFromWishList=true'),
        findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tapping the cart icon also navigates to product details',
      (tester) async {
    await tester.pumpWidget(_wrapRouter(
        WishListWidget(wishlistModel: _wishlist(_product()), index: 2)));
    await tester.pump();

    await tester.tap(find.byIcon(Icons.shopping_cart));
    await tester.pumpAndSettle();

    expect(
        find.text(
            'ROUTE:/product-details?id=7&slug=panadol&isFromWishList=true'),
        findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('delete icon opens remove sheet and remove calls controller',
      (tester) async {
    final wishList = _FakeWishList();
    await tester.pumpWidget(_wrap(
      WishListWidget(wishlistModel: _wishlist(_product()), index: 3),
      wishList: wishList,
    ));
    await tester.pump();

    final deleteIcon = find.byWidgetPredicate(
        (w) => w is CustomAssetImageWidget && w.image == Images.delete);
    expect(deleteIcon, findsOneWidget);
    await tester.tap(deleteIcon);
    await tester.pumpAndSettle();

    expect(find.byType(RemoveFromWishlistBottomSheet), findsOneWidget);
    expect(find.text('Remove from Wish List'), findsOneWidget);
    expect(find.text('Remove this item form your Wish list'), findsOneWidget);

    await tester.tap(find.text('Remove'));
    await tester.pumpAndSettle();

    expect(wishList.removed, [(7, 3)]);
    expect(find.byType(RemoveFromWishlistBottomSheet), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('null wishlist model renders without throwing', (tester) async {
    await tester.pumpWidget(_wrap(const WishListWidget()));
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.byType(WishListWidget), findsOneWidget);
    expect(find.text(''), findsOneWidget);
  });

  testWidgets('malformed rating string does not crash the card', (tester) async {
    await tester.pumpWidget(_wrap(WishListWidget(
      wishlistModel: _wishlist(_product(reviewsAvgRating: 'N/A')),
    )));
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.text('Panadol'), findsOneWidget);
    expect(find.byIcon(Icons.star_rate_rounded), findsNothing);
  });
}
