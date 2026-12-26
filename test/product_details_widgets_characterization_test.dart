import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shimmer/shimmer.dart';
import 'package:flutter_sixvalley_ecommerce/common/basewidget/custom_image_widget.dart';
import 'package:flutter_sixvalley_ecommerce/data/model/image_full_url.dart';
import 'package:flutter_sixvalley_ecommerce/features/auth/controllers/auth_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/home/shimmers/order_details_shimmer.dart';
import 'package:flutter_sixvalley_ecommerce/features/home/shimmers/product_details_shimmer.dart';
import 'package:flutter_sixvalley_ecommerce/features/product/domain/models/product_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/product_details/controllers/product_details_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/product_details/domain/models/product_details_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/product_details/enums/preview_type.dart';
import 'package:flutter_sixvalley_ecommerce/features/product_details/widgets/product_image_widget.dart';
import 'package:flutter_sixvalley_ecommerce/features/product_details/widgets/product_title_widget.dart';
import 'package:flutter_sixvalley_ecommerce/features/product_details/widgets/promise_widget.dart';
import 'package:flutter_sixvalley_ecommerce/features/splash/controllers/splash_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/splash/domain/models/config_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/wishlist/controllers/wishlist_controller.dart';
import 'package:flutter_sixvalley_ecommerce/localization/app_localization.dart';
import 'package:flutter_sixvalley_ecommerce/localization/controllers/localization_controller.dart';
import 'package:flutter_sixvalley_ecommerce/theme/controllers/theme_controller.dart';
import 'package:flutter_sixvalley_ecommerce/theme/sigma_icons.dart';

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

class _FakeDetailsController extends Fake
    with ChangeNotifier
    implements ProductDetailsController {
  int? orderCountValue = 0;
  int? wishCountValue = 0;
  int? imageIndex = 0;
  String? sharableLinkValue;
  final List<String> imageUpdates = [];

  @override
  int? get orderCount => orderCountValue;
  @override
  int? get wishCount => wishCountValue;
  @override
  int? get imageSliderIndex => imageIndex;
  @override
  String? get sharableLink => sharableLinkValue;

  @override
  void setImageSliderSelectedIndex(int selectedIndex, {bool isUpdate = true}) {
    imageIndex = selectedIndex;
    imageUpdates.add('$selectedIndex:$isUpdate');
    notifyListeners();
  }

  @override
  PreviewType getFileType(String url) => PreviewType.others;
}

class _FakeSplash extends Fake with ChangeNotifier implements SplashController {
  _FakeSplash({List<CompanyReliability>? reliability})
      : _config = ConfigModel(
          currencyModel: 'single_currency',
          currencySymbolPosition: 'right',
          decimalPointSettings: 2,
          companyReliability: reliability,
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
  _FakeTheme({this.darkTheme = false});
  @override
  bool darkTheme;
}

class _FakeAuth extends Fake with ChangeNotifier implements AuthController {
  @override
  bool isLoggedIn() => false;
}

class _FakeWishList extends Fake with ChangeNotifier implements WishListController {
  @override
  List<int> get addedIntoWish => [];
}

class _FakeLocalization extends Fake
    with ChangeNotifier
    implements LocalizationController {
  @override
  bool get isLtr => true;
}

Widget _wrap(
  Widget child, {
  required ProductDetailsController details,
  SplashController? splash,
  ThemeController? theme,
  Locale locale = const Locale('en'),
  bool rtl = false,
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<ProductDetailsController>.value(value: details),
      ChangeNotifierProvider<SplashController>.value(
          value: splash ?? _FakeSplash()),
      ChangeNotifierProvider<ThemeController>.value(value: theme ?? _FakeTheme()),
      ChangeNotifierProvider<AuthController>.value(value: _FakeAuth()),
      ChangeNotifierProvider<WishListController>.value(value: _FakeWishList()),
      ChangeNotifierProvider<LocalizationController>.value(
          value: _FakeLocalization()),
    ],
    child: MaterialApp(
      locale: locale,
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: const [
        _LabelsDelegate(),
        ...GlobalMaterialLocalizations.delegates,
      ],
      home: Directionality(
        textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
        child: Scaffold(body: child),
      ),
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> prepareView(WidgetTester tester,
      {Size size = const Size(800, 2400)}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  }

  group('ProductTitleWidget', () {
    ProductDetailsModel product({
      String? productType = 'physical',
      double unitPrice = 200,
      double discount = 10,
      String discountType = 'percent',
      int? currentStock = 5,
    }) {
      return ProductDetailsModel(
        id: 7,
        name: 'QA Product',
        productType: productType,
        unitPrice: unitPrice,
        discount: discount,
        discountType: discountType,
        currentStock: currentStock,
        minimumOrderQty: 1,
        colors: [ColorModel.fromJson({'name': 'Blue', 'code': '#0055FF'})],
        choiceOptions: [
          ChoiceOptions(name: 'choice_1', title: 'size', options: ['Large']),
        ],
        variation: const [],
      );
    }

    testWidgets('renders discounted price, old price, stock, counts and options',
        (tester) async {
      await prepareView(tester);
      final details = _FakeDetailsController()
        ..orderCountValue = 3
        ..wishCountValue = 2;
      addTearDown(details.dispose);

      await tester.pumpWidget(_wrap(
        ProductTitleWidget(productModel: product()),
        details: details,
      ));
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(find.text('QA Product'), findsOneWidget);
      expect(find.text('\u2066180.00\u00A0EGP\u2069'), findsOneWidget);
      expect(find.text('\u2066200.00\u00A0EGP\u2069'), findsOneWidget);
      expect(find.text('In stock · \u20665\u2069 left'), findsOneWidget);
      expect(find.text('3 Orders'), findsOneWidget);
      expect(find.text('•'), findsOneWidget);
      expect(find.text('2 Wish Listed'), findsOneWidget);
      expect(find.text('Available'), findsOneWidget);
      expect(find.text('Color : '), findsOneWidget);
      expect(find.text('Size : '), findsOneWidget);
      expect(find.text('Large'), findsOneWidget);
    });

    testWidgets('orders row shows only present count', (tester) async {
      await prepareView(tester);
      final details = _FakeDetailsController()
        ..orderCountValue = 0
        ..wishCountValue = 4;
      addTearDown(details.dispose);

      await tester.pumpWidget(_wrap(
        ProductTitleWidget(productModel: product()),
        details: details,
      ));
      await tester.pump();

      expect(find.text('0 Orders'), findsNothing);
      expect(find.text('4 Wish Listed'), findsOneWidget);
      expect(find.text('•'), findsNothing);
    });

    testWidgets('digital product without stock or discount hides stock pill and old price',
        (tester) async {
      await prepareView(tester);
      final details = _FakeDetailsController();
      addTearDown(details.dispose);

      await tester.pumpWidget(_wrap(
        ProductTitleWidget(
          productModel: product(
            productType: 'digital',
            discount: 0,
            currentStock: null,
          ),
        ),
        details: details,
      ));
      await tester.pump();

      expect(find.text('QA Product'), findsOneWidget);
      expect(find.textContaining('In stock'), findsNothing);
      expect(find.textContaining('Out of stock'), findsNothing);
      expect(find.text('\u2066200.00\u00A0EGP\u2069'), findsOneWidget);
      expect(find.text('3 Orders'), findsNothing);
      expect(find.text('Wish Listed'), findsNothing);
    });

    testWidgets('arabic stock pill uses arabic wording and remaining stock',
        (tester) async {
      await prepareView(tester);
      final details = _FakeDetailsController();
      addTearDown(details.dispose);

      await tester.pumpWidget(_wrap(
        ProductTitleWidget(productModel: product()),
        details: details,
        locale: const Locale('ar'),
        rtl: true,
      ));
      await tester.pump();

      expect(find.text('متوفر · المتبقي من المخزون \u20665\u2069'), findsOneWidget);
    });
  });

  group('ProductImageWidget', () {
    ProductDetailsModel product({
      List<String> imagePaths = const [],
      String? productType = 'physical',
      double? discount = 0,
      String? previewPath,
    }) {
      return ProductDetailsModel(
        id: 9,
        name: 'QA Product',
        productType: productType,
        imagesFullUrl: [
          for (final path in imagePaths) ImageFullUrl(path: path),
        ],
        discount: discount,
        discountType: 'percent',
        previewFileFullUrl:
            previewPath == null ? null : ImageFullUrl(key: 'key', path: previewPath),
      );
    }

    testWidgets('multiple images show counter, dots and thumbnails and switch page',
        (tester) async {
      await prepareView(tester);
      final details = _FakeDetailsController();
      addTearDown(details.dispose);

      await tester.pumpWidget(_wrap(
        ProductImageWidget(
          productModel: product(imagePaths: [
            'https://example.test/1.png',
            'https://example.test/2.png',
            'https://example.test/3.png',
          ]),
          fromFlashDeals: false,
        ),
        details: details,
      ));
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(find.text('\u20661 / 3\u2069'), findsOneWidget);
      expect(find.byType(PageView), findsOneWidget);
      expect(find.byType(ListView), findsOneWidget);
      expect(find.byType(AnimatedContainer), findsNWidgets(6));

      final secondThumbnail = find.byWidgetPredicate((widget) =>
          widget is CustomImageWidget &&
          widget.image == 'https://example.test/2.png');
      expect(secondThumbnail, findsOneWidget);
      await tester.tap(secondThumbnail);
      await tester.pumpAndSettle();

      expect(details.imageIndex, 1);
      expect(find.text('\u20662 / 3\u2069'), findsOneWidget);
    });

    testWidgets('single image hides counter, dots and thumbnail strip',
        (tester) async {
      await prepareView(tester);
      final details = _FakeDetailsController();
      addTearDown(details.dispose);

      await tester.pumpWidget(_wrap(
        ProductImageWidget(
          productModel: product(imagePaths: ['https://example.test/1.png']),
          fromFlashDeals: false,
        ),
        details: details,
      ));
      await tester.pump();

      expect(find.textContaining('/ 1'), findsNothing);
      expect(find.byType(ListView), findsNothing);
      expect(find.byType(AnimatedContainer), findsNothing);
      expect(find.byType(PageView), findsOneWidget);
    });

    testWidgets('empty images show the no-photo placeholder',
        (tester) async {
      await prepareView(tester);
      final details = _FakeDetailsController();
      addTearDown(details.dispose);

      await tester.pumpWidget(_wrap(
        ProductImageWidget(productModel: product(), fromFlashDeals: false),
        details: details,
      ));
      await tester.pump();

      expect(find.byIcon(SigmaIcons.capsule), findsOneWidget);
      expect(find.byType(PageView), findsNothing);
    });

    testWidgets('digital product with preview shows preview chip and discount tag',
        (tester) async {
      await prepareView(tester);
      final details = _FakeDetailsController()
        ..sharableLinkValue = 'https://example.test/share';
      addTearDown(details.dispose);

      await tester.pumpWidget(_wrap(
        ProductImageWidget(
          productModel: product(
            imagePaths: ['https://example.test/1.png'],
            productType: 'digital',
            discount: 15,
            previewPath: 'https://example.test/preview.pdf',
          ),
          fromFlashDeals: false,
        ),
        details: details,
      ));
      await tester.pump();

      expect(find.text('Preview'), findsOneWidget);
      expect(find.byType(ActionChip), findsOneWidget);
      expect(find.text('-15.00 %'), findsOneWidget);
      expect(find.byIcon(SigmaIcons.share), findsOneWidget);
    });
  });

  group('PromiseWidget', () {
    testWidgets('filters enabled entries and sizes single item to screen width',
        (tester) async {
      await prepareView(tester, size: const Size(360, 800));
      final splash = _FakeSplash(reliability: [
        CompanyReliability(title: 'Fast delivery', status: 1),
        CompanyReliability(title: 'Hidden promise', status: 0),
      ]);
      addTearDown(splash.dispose);

      final details = _FakeDetailsController();
      addTearDown(details.dispose);

      await tester.pumpWidget(_wrap(
        const PromiseWidget(),
        details: details,
        splash: splash,
      ));
      await tester.pump();

      expect(find.text('Fast delivery'), findsOneWidget);
      expect(find.text('Hidden promise'), findsNothing);
      expect(tester.getSize(find.byType(PromiseItem)).width, 360);
    });

    testWidgets('two entries use half width and three entries use third width',
        (tester) async {
      await prepareView(tester, size: const Size(360, 800));
      final details = _FakeDetailsController();
      addTearDown(details.dispose);

      final two = _FakeSplash(reliability: [
        CompanyReliability(title: 'One', status: 1),
        CompanyReliability(title: 'Two', status: 1),
      ]);
      addTearDown(two.dispose);
      await tester.pumpWidget(_wrap(const PromiseWidget(),
          details: details, splash: two));
      await tester.pump();
      expect(find.byType(PromiseItem), findsNWidgets(2));
      expect(tester.getSize(find.byType(PromiseItem).first).width, 180);

      final three = _FakeSplash(reliability: [
        CompanyReliability(title: 'One', status: 1),
        CompanyReliability(title: 'Two', status: 1),
        CompanyReliability(title: 'Three', status: 1),
      ]);
      addTearDown(three.dispose);
      await tester.pumpWidget(_wrap(const PromiseWidget(),
          details: details, splash: three));
      await tester.pump();
      expect(find.byType(PromiseItem), findsNWidgets(3));
      expect(tester.getSize(find.byType(PromiseItem).first).width, closeTo(100, .01));
    });

    testWidgets('no enabled entries renders nothing', (tester) async {
      await prepareView(tester, size: const Size(360, 800));
      final splash = _FakeSplash(reliability: [
        CompanyReliability(title: 'Disabled', status: 0),
      ]);
      addTearDown(splash.dispose);
      final details = _FakeDetailsController();
      addTearDown(details.dispose);

      await tester.pumpWidget(_wrap(const PromiseWidget(),
          details: details, splash: splash));
      await tester.pump();

      expect(find.text('Disabled'), findsNothing);
      expect(find.byType(PromiseItem), findsNothing);
      expect(find.byType(SingleChildScrollView), findsNothing);
    });
  });

  group('Shimmers', () {
    testWidgets('OrderDetailsShimmer renders shimmer skeleton in light and dark',
        (tester) async {
      await prepareView(tester, size: const Size(400, 1200));
      final details = _FakeDetailsController();
      addTearDown(details.dispose);

      for (final dark in [false, true]) {
        final theme = _FakeTheme(darkTheme: dark);
        addTearDown(theme.dispose);
        await tester.pumpWidget(_wrap(
          const OrderDetailsShimmer(),
          details: details,
          theme: theme,
        ));
        await tester.pump();
        expect(tester.takeException(), isNull);
        expect(find.byType(Shimmer), findsOneWidget);
        expect(find.byType(SingleChildScrollView), findsOneWidget);
        expect(find.byType(Row), findsWidgets);
      }
    });

    testWidgets('ProductDetailsShimmer renders shimmer skeleton in dark theme',
        (tester) async {
      await prepareView(tester, size: const Size(400, 1200));
      final details = _FakeDetailsController();
      addTearDown(details.dispose);
      final theme = _FakeTheme(darkTheme: true);
      addTearDown(theme.dispose);

      await tester.pumpWidget(_wrap(
        const ProductDetailsShimmer(),
        details: details,
        theme: theme,
      ));
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(find.byType(Shimmer), findsOneWidget);
      expect(find.byType(SingleChildScrollView), findsOneWidget);
      expect(find.byType(Row), findsOneWidget);
    });
  });
}
