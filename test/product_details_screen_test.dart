import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_sixvalley_ecommerce/common/basewidget/no_internet_screen_widget.dart';
import 'package:flutter_sixvalley_ecommerce/common/basewidget/title_row_widget.dart';
import 'package:flutter_sixvalley_ecommerce/features/auth/controllers/auth_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/cart/controllers/cart_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/cart/domain/models/cart_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/deal/controllers/flash_deal_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/home/shimmers/product_details_shimmer.dart';
import 'package:flutter_sixvalley_ecommerce/features/product/controllers/product_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/product/domain/models/product_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/product_details/controllers/product_details_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/product_details/domain/models/product_details_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/product_details/enums/preview_type.dart';
import 'package:flutter_sixvalley_ecommerce/features/product_details/screens/product_details_screen.dart';
import 'package:flutter_sixvalley_ecommerce/features/product_details/widgets/bottom_cart_widget.dart';
import 'package:flutter_sixvalley_ecommerce/features/product_details/widgets/customer_product_actions.dart';
import 'package:flutter_sixvalley_ecommerce/features/product_details/widgets/product_image_widget.dart';
import 'package:flutter_sixvalley_ecommerce/features/product_details/widgets/product_specification_widget.dart';
import 'package:flutter_sixvalley_ecommerce/features/product_details/widgets/product_title_widget.dart';
import 'package:flutter_sixvalley_ecommerce/features/product_details/widgets/youtube_video_widget.dart';
import 'package:flutter_sixvalley_ecommerce/features/splash/controllers/splash_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/splash/domain/models/config_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/wishlist/controllers/wishlist_controller.dart';
import 'package:flutter_sixvalley_ecommerce/localization/app_localization.dart';
import 'package:flutter_sixvalley_ecommerce/localization/controllers/localization_controller.dart';
import 'package:flutter_sixvalley_ecommerce/main.dart';
import 'package:flutter_sixvalley_ecommerce/theme/controllers/theme_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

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

class _FakeProductDetailsController extends Fake
    with ChangeNotifier
    implements ProductDetailsController {
  ProductDetailsModel? model;
  bool loadingDetails = false;
  int? imageIndex = 0;
  String? _sharableLink;
  int? _orderCount;
  int? _wishCount;
  final List<String> calls = [];
  final List<String> youtubeChecks = [];

  @override
  bool get isDetails => loadingDetails;
  @override
  ProductDetailsModel? get productDetailsModel => model;
  @override
  int? get imageSliderIndex => imageIndex;
  @override
  String? get sharableLink => _sharableLink;
  @override
  int? get orderCount => _orderCount;
  @override
  int? get wishCount => _wishCount;
  @override
  int? get quantity => 1;
  @override
  int? get variantIndex => 0;
  @override
  List<int>? get variationIndex => const [0];
  @override
  int? get digitalVariationIndex => 0;
  @override
  int? get digitalVariationSubindex => 0;
  @override
  bool get isDownloadLoading => false;
  @override
  bool get isReviewSelected => false;

  @override
  Future<void> getProductDetails(BuildContext context, String productId, String slug) async {
    calls.add('details:$productId:$slug');
  }

  @override
  void removePrevLink() {
    calls.add('removePrevLink');
  }

  @override
  void getCount(String productID, BuildContext context) {
    calls.add('count:$productID');
  }

  @override
  void getSharableLink(String productID, BuildContext context) {
    calls.add('link:$productID');
  }

  @override
  void setImageSliderSelectedIndex(int selectedIndex, {bool isUpdate = true}) {
    calls.add('image:$selectedIndex:$isUpdate');
    imageIndex = selectedIndex;
  }

  @override
  bool isValidYouTubeUrl(String url) {
    youtubeChecks.add(url);
    return url.contains('youtube.com/watch?v=');
  }

  @override
  PreviewType getFileType(String url) => PreviewType.others;
  @override
  void previewDownload({required String url, required String fileName, bool isIos = false}) {}
  @override
  void updateProductRestock({String? variantKey}) {}
  @override
  void selectReviewSection(bool review, {bool isUpdate = true}) {}
  @override
  void setQuantity(int value, {bool isUpdate = true}) {}
  @override
  void initData(ProductDetailsModel product, int? minimumOrderQuantity, BuildContext context) {}
  @override
  void initDigitalVariationIndex() {}
  @override
  void setCartVariantIndex(int? minimumOrderQuantity, int index, BuildContext context) {}
  @override
  void setCartVariationIndex(int? minimumOrderQuantity, int index, int i, BuildContext context) {}
  @override
  void setDigitalVariationIndex(int? minimumOrderQuantity, int index, int subIndex, BuildContext context) {}
}

class _FakeProductController extends Fake with ChangeNotifier implements ProductController {
  @override
  List<Product>? relatedProductList;
  final List<String> calls = [];
  @override
  void removePrevRelatedProduct() {
    calls.add('removeRelated');
    relatedProductList = null;
  }

  @override
  void initRelatedProductList(String id, BuildContext context) {
    calls.add('related:$id');
    relatedProductList ??= [];
  }
}

class _FakeFlashDealController extends Fake
    with ChangeNotifier
    implements FlashDealController {
  @override
  Duration? duration;
}

class _FakeAuth extends Fake with ChangeNotifier implements AuthController {
  @override
  bool isLoggedIn() => false;
}

class _FakeWishList extends Fake with ChangeNotifier implements WishListController {
  @override
  List<int> addedIntoWish = [];
}

class _FakeCart extends Fake with ChangeNotifier implements CartController {
  @override
  List<CartModel> cartList = [];
}

class _FakeSplash extends Fake with ChangeNotifier implements SplashController {
  _FakeSplash()
      : _config = ConfigModel(
          currencyModel: 'single_currency',
          currencySymbolPosition: 'right',
          decimalPointSettings: 2,
        );
  final ConfigModel _config;
  @override
  ConfigModel? get configModel => _config;
  @override
  CurrencyList? get myCurrency =>
      CurrencyList(symbol: 'EGP', exchangeRate: 1.0, code: 'EGP');
  @override
  CurrencyList? get usdCurrency =>
      CurrencyList(symbol: 'USD', exchangeRate: 1.0, code: 'USD');
}

class _FakeTheme extends Fake with ChangeNotifier implements ThemeController {
  @override
  bool get darkTheme => false;
}

class _FakeLocalization extends Fake
    with ChangeNotifier
    implements LocalizationController {
  @override
  bool get isLtr => true;
}

class _Controllers {
  _Controllers({
    required this.details,
    required this.product,
    required this.flash,
  });
  final _FakeProductDetailsController details;
  final _FakeProductController product;
  final _FakeFlashDealController flash;
}

Widget _wrap(Widget screen, _Controllers controllers) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<ProductDetailsController>.value(value: controllers.details),
      ChangeNotifierProvider<ProductController>.value(value: controllers.product),
      ChangeNotifierProvider<FlashDealController>.value(value: controllers.flash),
      ChangeNotifierProvider<AuthController>.value(value: _FakeAuth()),
      ChangeNotifierProvider<WishListController>.value(value: _FakeWishList()),
      ChangeNotifierProvider<CartController>.value(value: _FakeCart()),
      ChangeNotifierProvider<SplashController>.value(value: _FakeSplash()),
      ChangeNotifierProvider<ThemeController>.value(value: _FakeTheme()),
      ChangeNotifierProvider<LocalizationController>.value(value: _FakeLocalization()),
    ],
    child: MaterialApp(
      navigatorKey: navigatorKey,
      locale: const Locale('en'),
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: const [
        _TestLabelsDelegate(),
        ...GlobalMaterialLocalizations.delegates,
      ],
      home: screen,
    ),
  );
}

Map<String, dynamic> _baseProductJson() => Map<String, dynamic>.from(jsonDecode(
    File('test/fixtures/product_details_without_shipping_cost.json').readAsStringSync()));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> prepareView(WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  }

  _Controllers controllersFor(ProductDetailsModel? model, {bool detailsLoading = false}) {
    final controllers = _Controllers(
      details: _FakeProductDetailsController()
        ..model = model
        ..loadingDetails = detailsLoading,
      product: _FakeProductController(),
      flash: _FakeFlashDealController(),
    );
    return controllers;
  }

  testWidgets('loaded product renders sections and triggers the initial data loads once',
      (tester) async {
    await prepareView(tester);
    final controllers = controllersFor(ProductDetailsModel.fromJson(_baseProductJson()));
    await tester.pumpWidget(_wrap(
        ProductDetails(productId: 1, slug: 'qa-product-a'), controllers));
    await tester.pumpAndSettle();

    expect(controllers.details.calls, [
      'details:qa-product-a:qa-product-a',
      'removePrevLink',
      'count:qa-product-a',
      'link:qa-product-a',
      'image:0:false',
    ]);
    expect(controllers.product.calls, ['removeRelated', 'related:qa-product-a']);

    expect(find.text('Product Details'), findsOneWidget);
    expect(find.text('QA Product A'), findsOneWidget);
    expect(find.byType(ProductImageWidget), findsOneWidget);
    expect(find.byType(ProductTitleWidget), findsOneWidget);
    expect(find.byType(CustomerProductActions), findsOneWidget);
    expect(find.byType(ProductSpecificationWidget), findsOneWidget);
    expect(find.byType(BottomCartWidget), findsOneWidget);
    expect(find.text('Add to cart'), findsOneWidget);
    expect(find.text('Buy now, pay later'), findsOneWidget);
    expect(find.text('A problem with this product?'), findsOneWidget);
    expect(find.text('Similar products'), findsNothing);
    expect(find.byType(YoutubeVideoWidget), findsNothing);
    expect(find.byType(ProductDetailsShimmer), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('loading state shows the shimmer without the cart bar', (tester) async {
    await prepareView(tester);
    final controllers = controllersFor(null, detailsLoading: true);
    await tester.pumpWidget(_wrap(
        const ProductDetails(productId: 1, slug: 'qa-product-a'), controllers));
    await tester.pump();

    expect(find.byType(ProductDetailsShimmer), findsOneWidget);
    expect(find.byType(ProductImageWidget), findsNothing);
    expect(find.byType(BottomCartWidget), findsNothing);
  });

  testWidgets('missing product shows the empty state without the cart bar', (tester) async {
    await prepareView(tester);
    final json = _baseProductJson()..['user_id'] = null;
    final controllers = controllersFor(ProductDetailsModel.fromJson(json));
    await tester.pumpWidget(_wrap(
        const ProductDetails(productId: 1, slug: 'qa-product-a'), controllers));
    await tester.pumpAndSettle();

    expect(find.byType(NoInternetOrDataScreenWidget), findsOneWidget);
    expect(find.text('No Product Found'), findsOneWidget);
    expect(find.byType(ProductImageWidget), findsNothing);
    expect(find.byType(BottomCartWidget), findsNothing);
  });

  testWidgets('digital product shows publishing house and authors metadata', (tester) async {
    await prepareView(tester);
    final json = _baseProductJson()
      ..['product_type'] = 'digital'
      ..['details'] = null
      ..['production_date'] = null
      ..['expiry_date'] = null
      ..['digital_product_publishing_house_names'] = ['House A']
      ..['digital_product_authors_names'] = ['Author B'];
    final controllers = controllersFor(ProductDetailsModel.fromJson(json));
    await tester.pumpWidget(_wrap(
        const ProductDetails(productId: 1, slug: 'qa-product-a'), controllers));
    await tester.pumpAndSettle();

    final richText = tester.widget<RichText>(find.byWidgetPredicate((widget) =>
        widget is RichText &&
        widget.text.toPlainText().contains('Publishing House: ')));
    expect(richText.text.toPlainText(), contains('House A '));
    expect(richText.text.toPlainText(), contains('Author: '));
    expect(richText.text.toPlainText(), contains('Author B '));
    expect(find.byType(ProductSpecificationWidget), findsNothing);
  });

  testWidgets('medical device products hide the buy-now-pay-later tile', (tester) async {
    await prepareView(tester);
    final json = _baseProductJson()..['medical_device_id'] = 5;
    final controllers = controllersFor(ProductDetailsModel.fromJson(json));
    await tester.pumpWidget(_wrap(
        const ProductDetails(productId: 1, slug: 'qa-product-a'), controllers));
    await tester.pumpAndSettle();

    expect(find.text('Buy now, pay later'), findsNothing);
    expect(find.text('A problem with this product?'), findsOneWidget);
  });

  testWidgets('invalid video urls are checked and do not render a webview', (tester) async {
    await prepareView(tester);
    final json = _baseProductJson()..['video_url'] = 'https://example.test/not-youtube';
    final controllers = controllersFor(ProductDetailsModel.fromJson(json));
    await tester.pumpWidget(_wrap(
        const ProductDetails(productId: 1, slug: 'qa-product-a'), controllers));
    await tester.pumpAndSettle();

    expect(controllers.details.youtubeChecks, ['https://example.test/not-youtube']);
    expect(find.byType(YoutubeVideoWidget), findsNothing);
  });

  testWidgets('flash deal banner shows countdown boxes when a duration exists',
      (tester) async {
    await prepareView(tester);
    final controllers = controllersFor(ProductDetailsModel.fromJson(_baseProductJson()));
    controllers.flash.duration =
        const Duration(days: 1, hours: 2, minutes: 3, seconds: 4);
    await tester.pumpWidget(_wrap(
        const ProductDetails(productId: 1, slug: 'qa-product-a', fromFlashDeals: true),
        controllers));
    await tester.pumpAndSettle();

    expect(
        find.text('This product is now on a flash deal. Grab it while it lasts!'),
        findsOneWidget);
    final boxes = tester.widgetList<TimerBox>(find.byType(TimerBox)).toList();
    expect(boxes.map((box) => box.time).toList(), [1, 2, 3, 4]);
    expect(find.text('01'), findsOneWidget);
    expect(find.text('02'), findsOneWidget);
    expect(find.text('03'), findsOneWidget);
    expect(find.text('04'), findsOneWidget);
    expect(find.text('Days'), findsOneWidget);
    expect(find.text('Hours'), findsOneWidget);
    expect(find.text('Mins'), findsOneWidget);
    expect(find.text('Sec'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('flash deal banner without a duration lays out without a render error',
      (tester) async {
    await prepareView(tester);
    final controllers = controllersFor(ProductDetailsModel.fromJson(_baseProductJson()));
    controllers.flash.duration = null;
    await tester.pumpWidget(_wrap(
        const ProductDetails(productId: 1, slug: 'qa-product-a', fromFlashDeals: true),
        controllers));

    expect(
        find.text('This product is now on a flash deal. Grab it while it lasts!'),
        findsOneWidget);
    expect(find.byType(TimerBox), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
