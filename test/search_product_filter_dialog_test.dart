import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_sixvalley_ecommerce/common/basewidget/product_filter_dialog_widget.dart';
import 'package:flutter_sixvalley_ecommerce/data/model/api_response.dart';
import 'package:flutter_sixvalley_ecommerce/features/brand/controllers/brand_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/brand/domain/models/brand_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/category/controllers/category_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/category/domain/models/category_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/search_product/controllers/search_product_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/search_product/domain/services/search_product_service_interface.dart';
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
  @override
  Future getAuthorList(String? slug) async => ApiResponseModel.withSuccess(
        Response<dynamic>(
          requestOptions: RequestOptions(path: '/authors'),
          statusCode: 200,
          data: [
            {'id': 501, 'name': 'Dr. Ahmed'},
            {'id': 502, 'name': 'Dr. Mona'},
          ],
        ),
      );

  @override
  Future getPublishingHouse(String? slug) async => ApiResponseModel.withSuccess(
        Response<dynamic>(
          requestOptions: RequestOptions(path: '/publishers'),
          statusCode: 200,
          data: [
            {'id': 601, 'name': 'Sigma Press'},
          ],
        ),
      );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeSearchProductController extends SearchProductController {
  final List<_SearchCall> searchCalls = [];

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
}

class _FakeCategoryController extends CategoryController {
  bool resetCalled = false;

  _FakeCategoryController(List<CategoryModel> initialCategories)
      : super(categoryServiceInterface: null) {
    filteredCategoryList.addAll(initialCategories);
  }

  @override
  Future<void> resetChecked() async {
    resetCalled = true;
    for (final cat in filteredCategoryList) {
      cat.isSelected = false;
      for (final sub in cat.subCategories ?? const <SubCategory>[]) {
        sub.isSelected = false;
      }
    }
    notifyListeners();
  }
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

  _FakeSplashController(this._overrideConfig)
      : super(splashServiceInterface: null);

  @override
  ConfigModel? get configModel => _overrideConfig;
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

Future<void> _pumpFilterDialog(
  WidgetTester tester, {
  required _FakeSearchProductController searchController,
  required _FakeCategoryController categoryController,
  required _FakeBrandController brandController,
  required SplashController splashController,
  required ThemeController themeController,
}) async {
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
                  builder: (_) => const ProductFilterDialog(),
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

  testWidgets(
      'selects category, subcategory, brand, author, publishing house and applies exact encoded filter payload',
      (tester) async {
    final search = _FakeSearchProductController();
    await search.getAuthorList(null);
    await search.getPublishingHouseList(null);
    search.searchController.text = 'monitor';
    search.sortText = 'low-high';
    search.minPriceForFilter = 10;
    search.maxPriceForFilter = 250;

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
      }),
    ]);
    final brands = _FakeBrandController([
      BrandModel.fromJson({'id': 301, 'name': 'SigmaMed'}),
      BrandModel.fromJson({'id': 302, 'name': 'CarePlus'}),
    ]);
    final splash =
        _FakeSplashController(ConfigModel(digitalProductSetting: '1'));

    addTearDown(search.dispose);
    addTearDown(categories.dispose);
    addTearDown(brands.dispose);
    addTearDown(splash.dispose);

    await _pumpFilterDialog(
      tester,
      searchController: search,
      categoryController: categories,
      brandController: brands,
      splashController: splash,
      themeController: themeController,
    );

    // Categories, brands, authors, publishing house all render for productTypeIndex 0.
    expect(find.text('Diagnostics'), findsOneWidget);
    expect(find.text('ECG'), findsNothing);
    expect(find.text('SigmaMed'), findsOneWidget);
    expect(find.text('Dr. Ahmed'), findsOneWidget);
    expect(find.text('Sigma Press'), findsOneWidget);

    // Select category -> reveals subcategories; select subcategory.
    await tester.tap(find.text('Diagnostics'));
    await tester.pumpAndSettle();
    expect(find.text('ECG'), findsOneWidget);
    await tester.tap(find.text('ECG'));
    await tester.pumpAndSettle();

    // Select brand, author, publishing house.
    await tester.ensureVisible(find.text('SigmaMed'));
    await tester.tap(find.text('SigmaMed'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Dr. Ahmed'));
    await tester.tap(find.text('Dr. Ahmed'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Sigma Press'));
    await tester.tap(find.text('Sigma Press'));
    await tester.pumpAndSettle();

    // Apply filters.
    await tester.tap(find.text('Apply'));
    await tester.pumpAndSettle();

    expect(search.isFilterApplied, isTrue);
    expect(search.searchCalls, hasLength(1));
    final call = search.searchCalls.single;
    expect(call.query, 'monitor');
    expect(call.offset, 1);
    expect(call.categoryIds, '[10,101]');
    expect(call.brandIds, '[301]');
    expect(call.authorIds, '[501]');
    expect(call.publishingIds, '[601]');
    expect(call.sort, 'low-high');
    expect(call.priceMin, '10.0');
    expect(call.priceMax, '250.0');
    expect(find.byType(ProductFilterDialog), findsNothing);
  });

  testWidgets('product type dropdown toggles brand vs author/publishing sections and reset clears all filters',
      (tester) async {
    final search = _FakeSearchProductController();
    await search.getAuthorList(null);
    await search.getPublishingHouseList(null);
    search.searchController.text = 'kit';

    final categories = _FakeCategoryController([
      CategoryModel.fromJson({'id': 10, 'name': 'Diagnostics'}),
    ]);
    final brands = _FakeBrandController([
      BrandModel.fromJson({'id': 301, 'name': 'SigmaMed'}),
    ]);
    final splash =
        _FakeSplashController(ConfigModel(digitalProductSetting: '1'));

    addTearDown(search.dispose);
    addTearDown(categories.dispose);
    addTearDown(brands.dispose);
    addTearDown(splash.dispose);

    await _pumpFilterDialog(
      tester,
      searchController: search,
      categoryController: categories,
      brandController: brands,
      splashController: splash,
      themeController: themeController,
    );

    // Switch product type to 'digital' (index 2) -> brand hidden, author visible.
    await tester.tap(find.byType(DropdownButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Digital').last);
    await tester.pumpAndSettle();
    expect(search.productTypeIndex, 2);
    expect(find.text('SigmaMed'), findsNothing);
    expect(find.text('Dr. Ahmed'), findsOneWidget);

    // Switch product type to 'physical' (index 1) -> brand visible, author hidden.
    await tester.tap(find.byType(DropdownButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Physical').last);
    await tester.pumpAndSettle();
    expect(search.productTypeIndex, 1);
    expect(find.text('SigmaMed'), findsOneWidget);
    expect(find.text('Dr. Ahmed'), findsNothing);

    // Select a category so Reset appears, then tap Reset.
    await tester.tap(find.text('Diagnostics'));
    await tester.pumpAndSettle();
    expect(find.text('Reset'), findsOneWidget);

    await tester.tap(find.text('Reset'));
    await tester.pumpAndSettle();

    expect(categories.resetCalled, isTrue);
    expect(categories.selectedCategoryIds, isEmpty);
    expect(brands.selectedBrandIds, isEmpty);
    expect(search.isFilterApplied, isFalse);
    expect(search.productTypeIndex, 0);
    expect(search.searchCalls, hasLength(1));
    expect(search.searchCalls.single.categoryIds, '[]');
    expect(search.searchCalls.single.brandIds, '[]');
    expect(search.searchCalls.single.authorIds, '[]');
    expect(search.searchCalls.single.publishingIds, '[]');
    expect(search.searchCalls.single.priceMin, '');
    expect(search.searchCalls.single.priceMax, '');
    expect(find.byType(ProductFilterDialog), findsNothing);
  });

  testWidgets('FilterItemWidget and CategoryFilterItem reflect state and trigger callbacks',
      (tester) async {
    final search = _FakeSearchProductController();
    addTearDown(search.dispose);
    var tapped = false;

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<SearchProductController>.value(value: search),
          ChangeNotifierProvider<ThemeController>.value(value: themeController),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                const FilterItemWidget(title: 'Latest', index: 1),
                CategoryFilterItem(
                  title: 'Lab',
                  checked: false,
                  onTap: () => tapped = true,
                ),
              ],
            ),
          ),
        ),
      ),
    );

    expect(find.text('Latest'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.check_box_outline_blank_rounded).first);
    await tester.pump();
    expect(search.filterIndex, 1);
    expect(find.byIcon(Icons.check_box_rounded), findsOneWidget);

    await tester.tap(find.text('Lab'));
    expect(tapped, isTrue);
  });
}
