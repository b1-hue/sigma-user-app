import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_sixvalley_ecommerce/data/model/api_response.dart';
import 'package:flutter_sixvalley_ecommerce/features/brand/controllers/brand_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/category/controllers/category_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/search_product/controllers/search_product_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/search_product/domain/services/search_product_service_interface.dart';
import 'package:flutter_sixvalley_ecommerce/features/search_product/widgets/price_range_input_field.dart';
import 'package:flutter_sixvalley_ecommerce/features/search_product/widgets/search_filter_bottom_sheet_widget.dart';
import 'package:flutter_sixvalley_ecommerce/features/splash/controllers/splash_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/splash/domain/models/config_model.dart';
import 'package:flutter_sixvalley_ecommerce/localization/app_localization.dart';
import 'package:flutter_sixvalley_ecommerce/main.dart';
import 'package:flutter_sixvalley_ecommerce/theme/controllers/theme_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeSearchService implements SearchProductServiceInterface {
  ApiResponseModel? response;

  @override
  Future<dynamic> getSearchProductList(
    String query,
    String? categoryIds,
    String? brandIds,
    String? authorIds,
    String? publishingIds,
    String? sort,
    String? priceMin,
    String? priceMax,
    int offset,
    String? productType,
  ) async {
    return response!;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeSearchProductController extends SearchProductController {
  _FakeSearchProductController()
      : super(searchProductServiceInterface: _FakeSearchService());

  @override
  Future searchProduct({
    required String query,
    String? categoryIds,
    String? brandIds,
    String? authorIds,
    String? publishingIds,
    String? sort,
    String? priceMin,
    String? priceMax,
    required int offset,
  }) async {}

  Future<void> primePrices({num min = 10, num max = 200}) async {
    final service = searchProductServiceInterface as _FakeSearchService;
    service.response = ApiResponseModel.withSuccess(
      Response<dynamic>(
        requestOptions: RequestOptions(path: '/filter'),
        statusCode: 200,
        data: {
          'total_size': 0,
          'limit': 20,
          'offset': 1,
          'min_price': min,
          'max_price': max,
          'products': <Map<String, dynamic>>[],
        },
        headers: Headers.fromMap({
          'content-type': ['application/json'],
        }),
      ),
    );
    await super.searchProduct(query: 'prime', offset: 1);
    searchController.text = '';
  }
}

class _FakeCategoryController extends CategoryController {
  _FakeCategoryController() : super(categoryServiceInterface: null);

  @override
  Future<void> resetChecked() async {}
}

class _FakeBrandController extends BrandController {
  _FakeBrandController() : super(brandRepo: null);
}

class _FakeSplashController extends SplashController {
  final ConfigModel? _overrideConfig;
  final CurrencyList? _myCurrency;
  final CurrencyList? _usdCurrency;

  _FakeSplashController(
    this._overrideConfig, {
    CurrencyList? myCurrency,
    CurrencyList? usdCurrency,
  })  : _myCurrency = myCurrency,
        _usdCurrency = usdCurrency,
        super(splashServiceInterface: null);

  @override
  ConfigModel? get configModel => _overrideConfig;

  @override
  CurrencyList? get myCurrency => _myCurrency;

  @override
  CurrencyList? get usdCurrency => _usdCurrency;
}

class _SyncAppLocalizationDelegate
    extends LocalizationsDelegate<AppLocalization> {
  final AppLocalization localization;
  const _SyncAppLocalizationDelegate(this.localization);

  @override
  bool isSupported(Locale locale) => true;

  @override
  Future<AppLocalization> load(Locale locale) =>
      SynchronousFuture<AppLocalization>(localization);

  @override
  bool shouldReload(covariant _SyncAppLocalizationDelegate old) =>
      old.localization != localization;
}

Future<void> _openSheet(
  WidgetTester tester, {
  required _FakeSearchProductController searchController,
  required ThemeController themeController,
}) async {
  tester.view.physicalSize = const Size(1000, 1400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  final categoryController = _FakeCategoryController();
  final brandController = _FakeBrandController();
  final splashController = _FakeSplashController(
    ConfigModel(
      currencyModel: 'single_currency',
      currencySymbolPosition: 'left',
      decimalPointSettings: 2,
      productMinUnitPriceRange: 0,
      productMaxUnitPriceRange: 1000,
    ),
    myCurrency: CurrencyList(symbol: 'E£', exchangeRate: 1, code: 'EGP'),
    usdCurrency: CurrencyList(symbol: r'$', exchangeRate: 1, code: 'USD'),
  );
  addTearDown(searchController.dispose);
  addTearDown(categoryController.dispose);
  addTearDown(brandController.dispose);
  addTearDown(splashController.dispose);

  final appLocalization = AppLocalization(const Locale('en'));
  await tester.runAsync(appLocalization.load);

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<SearchProductController>.value(
            value: searchController),
        ChangeNotifierProvider<CategoryController>.value(
            value: categoryController),
        ChangeNotifierProvider<BrandController>.value(value: brandController),
        ChangeNotifierProvider<SplashController>.value(value: splashController),
        ChangeNotifierProvider<ThemeController>.value(value: themeController),
      ],
      child: MaterialApp(
        navigatorKey: navigatorKey,
        locale: const Locale('en'),
        supportedLocales: const [Locale('en'), Locale('ar')],
        localizationsDelegates: [
          _SyncAppLocalizationDelegate(appLocalization),
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () {
                showModalBottomSheet<void>(
                  context: context,
                  isScrollControlled: true,
                  backgroundColor: Colors.transparent,
                  builder: (_) => const SearchFilterBottomSheet(),
                );
              },
              child: const Text('Open Filter'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text('Open Filter'));
  await tester.pumpAndSettle();
}

void main() {
  late ThemeController themeController;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    themeController = ThemeController(sharedPreferences: prefs);
  });

  tearDown(() {
    themeController.dispose();
  });

  testWidgets('clearing the min price field does not throw and leaves it empty',
      (tester) async {
    final search = _FakeSearchProductController();
    await search.primePrices();
    await _openSheet(
      tester,
      searchController: search,
      themeController: themeController,
    );

    final minField = tester
        .widget<PriceRangeInputField>(find.byType(PriceRangeInputField).at(0));
    expect(minField.textEditingController.text, '10.0');

    await tester.enterText(find.byType(TextField).at(0), '');
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(minField.textEditingController.text, isEmpty);
  });

  testWidgets('non numeric min price input does not throw', (tester) async {
    final search = _FakeSearchProductController();
    await search.primePrices();
    await _openSheet(
      tester,
      searchController: search,
      themeController: themeController,
    );

    await tester.enterText(find.byType(TextField).at(0), 'abc');
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(
      tester
          .widget<PriceRangeInputField>(find.byType(PriceRangeInputField).at(0))
          .textEditingController
          .text,
      isEmpty,
    );
  });

  testWidgets('invalid max field text does not crash the min field handler',
      (tester) async {
    final search = _FakeSearchProductController();
    await search.primePrices();
    await _openSheet(
      tester,
      searchController: search,
      themeController: themeController,
    );

    await tester.enterText(find.byType(TextField).at(1), 'abc');
    await tester.pump();
    await tester.enterText(find.byType(TextField).at(0), '5');
    await tester.pump();

    expect(tester.takeException(), isNull);
    await tester.pump(const Duration(milliseconds: 600));
    expect(tester.takeException(), isNull);
  });

  testWidgets('disposing the sheet cancels the pending debounce timer',
      (tester) async {
    final search = _FakeSearchProductController();
    await search.primePrices();
    await _openSheet(
      tester,
      searchController: search,
      themeController: themeController,
    );

    await tester.enterText(find.byType(TextField).at(1), '150');
    await tester.pump();
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 600));

    expect(tester.takeException(), isNull);
  });
}
