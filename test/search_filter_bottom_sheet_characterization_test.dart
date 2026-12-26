import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_sixvalley_ecommerce/common/basewidget/custom_button_widget.dart';
import 'package:flutter_sixvalley_ecommerce/common/basewidget/custom_directionality_widget.dart';
import 'package:flutter_sixvalley_ecommerce/data/model/api_response.dart';
import 'package:flutter_sixvalley_ecommerce/features/brand/controllers/brand_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/brand/domain/models/brand_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/category/controllers/category_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/category/domain/models/category_model.dart';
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

class _SearchCall {
  final String query;
  final String? categoryIds;
  final String? brandIds;
  final String? authorIds;
  final String? publishingIds;
  final String? sort;
  final String? priceMin;
  final String? priceMax;
  final int offset;

  _SearchCall({
    required this.query,
    this.categoryIds,
    this.brandIds,
    this.authorIds,
    this.publishingIds,
    this.sort,
    this.priceMin,
    this.priceMax,
    required this.offset,
  });
}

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

  final List<_SearchCall> searchCalls = [];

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
  }) async {
    searchCalls.add(_SearchCall(
      query: query,
      categoryIds: categoryIds,
      brandIds: brandIds,
      authorIds: authorIds,
      publishingIds: publishingIds,
      sort: sort,
      priceMin: priceMin,
      priceMax: priceMax,
      offset: offset,
    ));
  }

  Future<void> primePrices({num min = 10, num max = 200}) async {
    final service =
        searchProductServiceInterface as _FakeSearchService;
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
    searchCalls.clear();
    searchController.text = '';
  }
}

class _FakeCategoryController extends CategoryController {
  _FakeCategoryController(List<CategoryModel> initialCategories)
      : super(categoryServiceInterface: null) {
    filteredCategoryList.addAll(initialCategories);
  }

  @override
  Future<void> resetChecked() async {}
}

class _FakeBrandController extends BrandController {
  _FakeBrandController(List<BrandModel> initialBrands) : super(brandRepo: null) {
    brandList.addAll(initialBrands);
  }

  @override
  Future<void> getBrandList({required int offset, bool isUpdate = true}) async {}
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

_FakeSplashController _splashController() => _FakeSplashController(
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

String _price(double value) =>
    '\u2066E£\u00A0${value.toStringAsFixed(2)}\u2069';

Future<void> _pumpSheet(
  WidgetTester tester, {
  required _FakeSearchProductController searchController,
  required _FakeCategoryController categoryController,
  required _FakeBrandController brandController,
  required SplashController splashController,
  required ThemeController themeController,
}) async {
  tester.view.physicalSize = const Size(1000, 1400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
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

  testWidgets('renders price range, sort options, inputs and translated labels',
      (tester) async {
    final search = _FakeSearchProductController();
    await search.primePrices();
    search.searchController.text = 'monitor';
    final categories = _FakeCategoryController([]);
    final brands = _FakeBrandController([]);
    final splash = _splashController();

    addTearDown(search.dispose);
    addTearDown(categories.dispose);
    addTearDown(brands.dispose);
    addTearDown(splash.dispose);

    await _pumpSheet(
      tester,
      searchController: search,
      categoryController: categories,
      brandController: brands,
      splashController: splash,
      themeController: themeController,
    );

    expect(find.byType(SearchFilterBottomSheet), findsOneWidget);
    expect(find.text('Price Range'), findsOneWidget);
    expect(find.text('Sort'), findsOneWidget);
    expect(find.byType(FilterItemWidget), findsNWidgets(6));
    expect(find.text('Default'), findsOneWidget);
    expect(find.text('Latest Products'), findsOneWidget);
    expect(find.text('Alphabetically A-Z'), findsOneWidget);
    expect(find.text('Alphabetically Z-A'), findsOneWidget);
    expect(find.text('Low to high price'), findsOneWidget);
    expect(find.text('High to low price'), findsOneWidget);
    expect(find.byIcon(Icons.radio_button_checked), findsOneWidget);
    expect(find.byIcon(Icons.radio_button_off), findsNWidgets(5));
    expect(find.text('Apply'), findsOneWidget);
    expect(find.text('Clear'), findsOneWidget);
    expect(find.byType(CustomButton), findsNWidgets(2));
    expect(find.byType(RangeSlider), findsOneWidget);
    expect(find.byType(PriceRangeInputField), findsNWidgets(2));
    expect(find.byType(CustomDirectionalityWidget), findsNWidgets(2));
    expect(find.text(' - '), findsOneWidget);
    expect(find.text(_price(10)), findsOneWidget);
    expect(find.text(_price(200)), findsOneWidget);
    expect(find.text('Min Price :'), findsOneWidget);
    expect(find.text('Max Price :'), findsOneWidget);

    final slider = tester.widget<RangeSlider>(find.byType(RangeSlider));
    expect(slider.values, const RangeValues(10, 200));
    expect(slider.min, 0);
    expect(slider.max, 1000);
    expect(slider.divisions, 1000);
    expect(slider.labels, const RangeLabels('10', '200'));

    final minField =
        tester.widget<PriceRangeInputField>(find.byType(PriceRangeInputField).at(0));
    final maxField =
        tester.widget<PriceRangeInputField>(find.byType(PriceRangeInputField).at(1));
    expect(minField.title, 'min_price');
    expect(maxField.title, 'max_price');
    expect(minField.textEditingController.text, '10.0');
    expect(maxField.textEditingController.text, '200.0');
    expect(minField.hintText, '10.0');
    expect(maxField.hintText, '200.0');

    final activeItem = find.byType(FilterItemWidget).at(0);
    expect(
      find.descendant(
          of: activeItem, matching: find.byIcon(Icons.radio_button_checked)),
      findsOneWidget,
    );
  });

  testWidgets('starts with zero range when controller has no stored prices',
      (tester) async {
    final search = _FakeSearchProductController();
    final categories = _FakeCategoryController([]);
    final brands = _FakeBrandController([]);
    final splash = _splashController();

    addTearDown(search.dispose);
    addTearDown(categories.dispose);
    addTearDown(brands.dispose);
    addTearDown(splash.dispose);

    await _pumpSheet(
      tester,
      searchController: search,
      categoryController: categories,
      brandController: brands,
      splashController: splash,
      themeController: themeController,
    );

    final slider = tester.widget<RangeSlider>(find.byType(RangeSlider));
    expect(slider.values, const RangeValues(0, 0));
    final minField =
        tester.widget<PriceRangeInputField>(find.byType(PriceRangeInputField).at(0));
    final maxField =
        tester.widget<PriceRangeInputField>(find.byType(PriceRangeInputField).at(1));
    expect(minField.textEditingController.text, isEmpty);
    expect(maxField.textEditingController.text, isEmpty);
    expect(minField.hintText, '0.0');
    expect(maxField.hintText, '0.0');
  });

  testWidgets('tapping a sort option updates provider filter index and radio icon',
      (tester) async {
    final search = _FakeSearchProductController();
    final categories = _FakeCategoryController([]);
    final brands = _FakeBrandController([]);
    final splash = _splashController();

    addTearDown(search.dispose);
    addTearDown(categories.dispose);
    addTearDown(brands.dispose);
    addTearDown(splash.dispose);

    await _pumpSheet(
      tester,
      searchController: search,
      categoryController: categories,
      brandController: brands,
      splashController: splash,
      themeController: themeController,
    );

    final itemOne = find.byType(FilterItemWidget).at(1);
    await tester.tap(find.descendant(of: itemOne, matching: find.byType(InkWell)));
    await tester.pump();

    expect(search.filterIndex, 1);
    expect(
      find.descendant(
          of: itemOne, matching: find.byIcon(Icons.radio_button_checked)),
      findsOneWidget,
    );
    final itemZero = find.byType(FilterItemWidget).at(0);
    expect(
      find.descendant(
          of: itemZero, matching: find.byIcon(Icons.radio_button_off)),
      findsOneWidget,
    );

    final itemFive = find.byType(FilterItemWidget).at(5);
    await tester.tap(find.descendant(of: itemFive, matching: find.byType(InkWell)));
    await tester.pump();
    expect(search.filterIndex, 5);
    expect(
      find.descendant(
          of: itemFive, matching: find.byIcon(Icons.radio_button_checked)),
      findsOneWidget,
    );
    expect(search.searchCalls, isEmpty);
  });

  testWidgets('slider changes update provider values, text fields, labels and thumb shape',
      (tester) async {
    final search = _FakeSearchProductController();
    await search.primePrices();
    final categories = _FakeCategoryController([]);
    final brands = _FakeBrandController([]);
    final splash = _splashController();

    addTearDown(search.dispose);
    addTearDown(categories.dispose);
    addTearDown(brands.dispose);
    addTearDown(splash.dispose);

    await _pumpSheet(
      tester,
      searchController: search,
      categoryController: categories,
      brandController: brands,
      splashController: splash,
      themeController: themeController,
    );

    final slider = tester.widget<RangeSlider>(find.byType(RangeSlider));
    slider.onChanged!(const RangeValues(25, 75));
    await tester.pump();

    expect(search.minFilterValue, 25);
    expect(search.maxFilterValue, 75);
    final updatedSlider = tester.widget<RangeSlider>(find.byType(RangeSlider));
    expect(updatedSlider.values, const RangeValues(25, 75));
    expect(updatedSlider.labels, const RangeLabels('25', '75'));
    expect(find.text(_price(25)), findsOneWidget);
    expect(find.text(_price(75)), findsOneWidget);
    expect(find.text(_price(10)), findsNothing);
    expect(find.text(_price(200)), findsNothing);

    final minField =
        tester.widget<PriceRangeInputField>(find.byType(PriceRangeInputField).at(0));
    final maxField =
        tester.widget<PriceRangeInputField>(find.byType(PriceRangeInputField).at(1));
    expect(minField.textEditingController.text, '25.0');
    expect(maxField.textEditingController.text, '75.0');
    expect(minField.hintText, '25.0');
    expect(maxField.hintText, '75.0');

    final sliderTheme = tester.widget<SliderTheme>(find.byType(SliderTheme).first);
    final shape = sliderTheme.data.rangeThumbShape as IndicatorRangeSliderThumbShape;
    expect(shape.start, 25);
    expect(shape.end, 75);
  });

  testWidgets('min price input updates range and resets when exceeding max field',
      (tester) async {
    final search = _FakeSearchProductController();
    await search.primePrices();
    final categories = _FakeCategoryController([]);
    final brands = _FakeBrandController([]);
    final splash = _splashController();

    addTearDown(search.dispose);
    addTearDown(categories.dispose);
    addTearDown(brands.dispose);
    addTearDown(splash.dispose);

    await _pumpSheet(
      tester,
      searchController: search,
      categoryController: categories,
      brandController: brands,
      splashController: splash,
      themeController: themeController,
    );

    final minField =
        tester.widget<PriceRangeInputField>(find.byType(PriceRangeInputField).at(0));
    minField.onInputChanged!('40');
    await tester.pump();

    expect(tester.widget<RangeSlider>(find.byType(RangeSlider)).values,
        const RangeValues(40, 200));
    expect(minField.textEditingController.text, '10.0');

    minField.textEditingController.text = '250';
    minField.onInputChanged!('250');
    await tester.pump();

    expect(minField.textEditingController.text, '10.0');
    expect(tester.widget<RangeSlider>(find.byType(RangeSlider)).values,
        const RangeValues(40, 200));
  });

  testWidgets('max price input debounces range updates and enforces config upper bound',
      (tester) async {
    final search = _FakeSearchProductController();
    await search.primePrices();
    final categories = _FakeCategoryController([]);
    final brands = _FakeBrandController([]);
    final splash = _splashController();

    addTearDown(search.dispose);
    addTearDown(categories.dispose);
    addTearDown(brands.dispose);
    addTearDown(splash.dispose);

    await _pumpSheet(
      tester,
      searchController: search,
      categoryController: categories,
      brandController: brands,
      splashController: splash,
      themeController: themeController,
    );

    final maxField =
        tester.widget<PriceRangeInputField>(find.byType(PriceRangeInputField).at(1));
    maxField.textEditingController.text = '150';
    maxField.onInputChanged!('150');
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.widget<RangeSlider>(find.byType(RangeSlider)).values,
        const RangeValues(10, 200));

    await tester.pump(const Duration(milliseconds: 250));
    expect(tester.widget<RangeSlider>(find.byType(RangeSlider)).values,
        const RangeValues(10, 150));
    expect(find.text(_price(150)), findsOneWidget);

    maxField.textEditingController.text = '1500';
    maxField.onInputChanged!('1500');
    await tester.pump();
    expect(maxField.textEditingController.text, '1000.0');
    await tester.pump(const Duration(milliseconds: 600));
    expect(tester.widget<RangeSlider>(find.byType(RangeSlider)).values,
        const RangeValues(10, 150));

    maxField.textEditingController.text = '5';
    maxField.onInputChanged!('5');
    await tester.pump(const Duration(milliseconds: 600));
    expect(tester.widget<RangeSlider>(find.byType(RangeSlider)).values,
        const RangeValues(10, 150));

    maxField.textEditingController.text = '';
    maxField.onInputChanged!('');
    await tester.pump(const Duration(milliseconds: 600));
    expect(maxField.textEditingController.text, isEmpty);
    expect(tester.widget<RangeSlider>(find.byType(RangeSlider)).values,
        const RangeValues(10, 150));
  });

  testWidgets('apply sends encoded category, brand, author and publishing ids then pops',
      (tester) async {
    final categories = _FakeCategoryController([
      CategoryModel.fromJson({
        'id': 10,
        'name': 'Diagnostics',
        'childes': [
          {'id': 101, 'name': 'ECG'},
          {'id': 102, 'name': 'Oximeters'},
        ],
      }),
      CategoryModel.fromJson({
        'id': 20,
        'name': 'Surgical',
        'childes': [
          {'id': 201, 'name': 'Scalpel'},
        ],
      }),
    ]);
    categories.filteredCategoryList[0].isSelected = true;
    categories.filteredCategoryList[0].subCategories![0].isSelected = true;
    categories.filteredCategoryList[0].subCategories![1].isSelected = false;
    categories.filteredCategoryList[1].isSelected = false;
    categories.filteredCategoryList[1].subCategories![0].isSelected = true;

    final brands = _FakeBrandController([
      BrandModel.fromJson({'id': 301, 'name': 'SigmaMed'}),
      BrandModel.fromJson({'id': 302, 'name': 'CarePlus'}),
    ]);
    brands.brandList[0].checked = true;
    brands.brandList[1].checked = false;

    final search = _FakeSearchProductController();
    await search.primePrices();
    search.searchController.text = 'monitor';
    search.sortText = 'low-high';
    search.selectedAuthorIds.add(501);
    search.publishingHouseIds.add(601);

    final splash = _splashController();

    addTearDown(search.dispose);
    addTearDown(categories.dispose);
    addTearDown(brands.dispose);
    addTearDown(splash.dispose);

    await _pumpSheet(
      tester,
      searchController: search,
      categoryController: categories,
      brandController: brands,
      splashController: splash,
      themeController: themeController,
    );

    final slider = tester.widget<RangeSlider>(find.byType(RangeSlider));
    slider.onChanged!(const RangeValues(25, 150));
    await tester.pump();

    await tester.tap(find.text('Apply'));
    await tester.pumpAndSettle();

    expect(search.searchCalls, hasLength(1));
    final call = search.searchCalls.single;
    expect(call.query, 'monitor');
    expect(call.offset, 1);
    expect(call.categoryIds, jsonEncode([10, 101]));
    expect(call.brandIds, jsonEncode([301]));
    expect(call.authorIds, jsonEncode([501]));
    expect(call.publishingIds, jsonEncode([601]));
    expect(call.sort, 'low-high');
    expect(call.priceMin, '25.0');
    expect(call.priceMax, '150.0');
    expect(search.isSortingApplied, isTrue);
    expect(search.isFilterApplied, isFalse);
    expect(find.byType(SearchFilterBottomSheet), findsNothing);
  });

  testWidgets('apply uses empty JSON arrays when no filters are selected',
      (tester) async {
    final search = _FakeSearchProductController();
    await search.primePrices();
    search.searchController.text = 'item';
    final categories = _FakeCategoryController([
      CategoryModel.fromJson({'id': 10, 'name': 'Diagnostics'}),
    ]);
    final brands = _FakeBrandController([
      BrandModel.fromJson({'id': 301, 'name': 'SigmaMed'}),
    ]);
    final splash = _splashController();

    addTearDown(search.dispose);
    addTearDown(categories.dispose);
    addTearDown(brands.dispose);
    addTearDown(splash.dispose);

    await _pumpSheet(
      tester,
      searchController: search,
      categoryController: categories,
      brandController: brands,
      splashController: splash,
      themeController: themeController,
    );

    await tester.tap(find.text('Apply'));
    await tester.pumpAndSettle();

    final call = search.searchCalls.single;
    expect(call.query, 'item');
    expect(call.categoryIds, '[]');
    expect(call.brandIds, '[]');
    expect(call.authorIds, '[]');
    expect(call.publishingIds, '[]');
    expect(call.priceMin, '10.0');
    expect(call.priceMax, '200.0');
  });

  testWidgets('clear resets filter index and apply flags then pops', (tester) async {
    final search = _FakeSearchProductController();
    await search.primePrices();
    search.setFilterIndex(2);
    search.setFilterApply(isFiltered: true, isSorted: true);
    final categories = _FakeCategoryController([]);
    final brands = _FakeBrandController([]);
    final splash = _splashController();

    addTearDown(search.dispose);
    addTearDown(categories.dispose);
    addTearDown(brands.dispose);
    addTearDown(splash.dispose);

    await _pumpSheet(
      tester,
      searchController: search,
      categoryController: categories,
      brandController: brands,
      splashController: splash,
      themeController: themeController,
    );

    await tester.tap(find.text('Clear'));
    await tester.pumpAndSettle();

    expect(search.filterIndex, 0);
    expect(search.sortText, 'default');
    expect(search.isSortingApplied, isFalse);
    expect(search.isFilterApplied, isTrue);
    expect(search.searchCalls, isEmpty);
    expect(find.byType(SearchFilterBottomSheet), findsNothing);
  });
}
