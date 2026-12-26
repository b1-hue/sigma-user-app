import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_sixvalley_ecommerce/data/model/api_response.dart';
import 'package:flutter_sixvalley_ecommerce/features/brand/controllers/brand_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/brand/domain/models/brand_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/category/controllers/category_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/category/domain/models/category_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/clearance_sale/screens/clearance_sale_all_product_screen.dart';
import 'package:flutter_sixvalley_ecommerce/features/product/controllers/product_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/product/domain/models/product_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/search_product/controllers/search_product_controller.dart';
import 'package:flutter_sixvalley_ecommerce/localization/app_localization.dart';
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

class _FakeBrand extends Fake with ChangeNotifier implements BrandController {
  @override
  final List<BrandModel> brandList = [];
  @override
  final List<int> selectedBrandIds = [];
}

class _FakeCategory extends Fake
    with ChangeNotifier
    implements CategoryController {
  @override
  final List<CategoryModel> categoryList = [];
  @override
  final List<int> selectedCategoryIds = [];
}

class _FakeSearch extends Fake
    with ChangeNotifier
    implements SearchProductController {
  @override
  int productTypeIndex = 0;
  @override
  final List<int> selectedAuthorIds = [];
  @override
  final List<int> publishingHouseIds = [];
  bool filterApplied = false;
  final List<bool> filterCalls = [];

  @override
  bool get isFilterApplied => filterApplied;

  @override
  void setFilterApply({bool? isFiltered, bool? isSorted, bool isUpdate = true}) {
    filterCalls.add(isFiltered ?? false);
    if (isFiltered != null) filterApplied = isFiltered;
  }
}

class _FakeProduct extends Fake
    with ChangeNotifier
    implements ProductController {
  @override
  bool isSearchLoading = false;
  @override
  bool isSearchActive = false;
  @override
  bool isFilterActive = false;
  @override
  String? searchText;
  @override
  ProductModel? clearanceSearchProductModel;

  final List<Map<String, dynamic>> requests = [];
  final List<String> calls = [];
  int nextStatus = 200;

  @override
  void setSearchText(String? value, {bool isUpdate = true}) {
    searchText = value;
    calls.add('set:$value');
  }

  @override
  void toggleSearchActive() {
    isSearchActive = !isSearchActive;
    calls.add('toggle');
  }

  @override
  Future<ApiResponseModel> getClearanceSearchProduct({
    required String query,
    String? categoryIds,
    String? brandIds,
    String? authorIds,
    String? publishingIds,
    String? sort,
    String? priceMin,
    String? priceMax,
    required int offset,
    String? productType,
    String offerType = 'clearance_sale',
    bool fromPaginantion = false,
    isNotify = true,
  }) async {
    requests.add({
      'query': query,
      'categoryIds': categoryIds,
      'brandIds': brandIds,
      'authorIds': authorIds,
      'publishingIds': publishingIds,
      'offset': offset,
      'productType': productType,
      'offerType': offerType,
      'fromPaginantion': fromPaginantion,
    });
    calls.add('get:$query:$offset');
    return ApiResponseModel.withSuccess(Response(
      requestOptions: RequestOptions(path: '/clearance'),
      statusCode: nextStatus,
      data: const {},
    ));
  }
}

void main() {
  late _FakeBrand brand;
  late _FakeCategory category;
  late _FakeSearch search;
  late _FakeProduct product;

  setUp(() {
    brand = _FakeBrand();
    category = _FakeCategory();
    search = _FakeSearch();
    product = _FakeProduct();
  });

  Future<BuildContext> openFilterRoute(WidgetTester tester) async {
    late BuildContext routeContext;
    await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider<BrandController>.value(value: brand),
        ChangeNotifierProvider<CategoryController>.value(value: category),
        ChangeNotifierProvider<SearchProductController>.value(value: search),
        ChangeNotifierProvider<ProductController>.value(value: product),
      ],
      child: MaterialApp(
        locale: const Locale('en'),
        supportedLocales: const [Locale('en')],
        localizationsDelegates: const [
          _LabelsDelegate(),
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (c) {
                    routeContext = c;
                    return const Scaffold(body: Text('filter-page'));
                  },
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('filter-page'), findsOneWidget);
    return routeContext;
  }

  testWidgets('applyFilter from pagination sends joined filter ids without popping',
      (tester) async {
    brand.brandList.add(BrandModel(id: 5)..checked = true);
    brand.brandList.add(BrandModel(id: 6)..checked = false);
    final sub22 = SubCategory(id: 22)..isSelected = true;
    final sub23 = SubCategory(id: 23)..isSelected = false;
    category.categoryList.add(CategoryModel(
        id: 1, subCategories: [sub22, sub23])
      ..isSelected = true);
    category.categoryList.add(CategoryModel(id: 2)..isSelected = false);
    search.selectedAuthorIds.addAll([7, 8]);
    search.publishingHouseIds.add(9);
    product.isSearchActive = true;
    product.searchText = 'gloves';
    final context = await openFilterRoute(tester);

    applyFilter(context: context, fromPagination: true, offset: 3);
    await tester.pumpAndSettle();

    expect(find.text('filter-page'), findsOneWidget);
    expect(search.filterCalls, [true]);
    expect(product.requests, hasLength(1));
    final request = product.requests.single;
    expect(request['query'], 'gloves');
    expect(request['categoryIds'], jsonEncode([1, 22]));
    expect(request['brandIds'], jsonEncode([5]));
    expect(request['authorIds'], jsonEncode([7, 8]));
    expect(request['publishingIds'], jsonEncode([9]));
    expect(request['offset'], 3);
    expect(request['productType'], 'all');
    expect(request['offerType'], 'clearance_sale');
    expect(request['fromPaginantion'], isTrue);
  });

  testWidgets('applyFilter non-pagination pops, sends offset 1 and marks filter active on 200',
      (tester) async {
    search.productTypeIndex = 1;
    product.isSearchActive = false;
    final context = await openFilterRoute(tester);

    applyFilter(context: context);
    await tester.pumpAndSettle();

    expect(find.text('filter-page'), findsNothing);
    expect(product.requests.single['offset'], 1);
    expect(product.requests.single['query'], '');
    expect(product.requests.single['categoryIds'], '[]');
    expect(product.requests.single['brandIds'], '[]');
    expect(product.requests.single['authorIds'], '[]');
    expect(product.requests.single['publishingIds'], '[]');
    expect(product.requests.single['productType'], 'physical');
    expect(product.requests.single['fromPaginantion'], isFalse);
    expect(product.isFilterActive, isTrue);

    // 500 response keeps the filter flag untouched.
    final context2 = await openFilterRoute(tester);
    product.isFilterActive = false;
    product.nextStatus = 500;
    search.productTypeIndex = 2;
    applyFilter(context: context2);
    await tester.pumpAndSettle();
    expect(find.text('filter-page'), findsNothing);
    expect(product.requests.last['productType'], 'digital');
    expect(product.isFilterActive, isFalse);
  });

  testWidgets('applyFilter skips filter flag when nothing selected and no product type, and stops while loading',
      (tester) async {
    search.productTypeIndex = 7;
    final context = await openFilterRoute(tester);
    applyFilter(context: context, fromPagination: true, offset: 0);
    await tester.pumpAndSettle();
    expect(search.filterCalls, isEmpty);
    expect(product.requests.single['offset'], 0);

    product.isSearchLoading = true;
    product.requests.clear();
    applyFilter(context: context);
    await tester.pumpAndSettle();
    expect(product.requests, isEmpty);
    expect(find.text('filter-page'), findsOneWidget);
    expect(search.filterCalls, isEmpty);
  });

  testWidgets('onClick handles empty, new search and closing search branches',
      (tester) async {
    final context = await openFilterRoute(tester);
    final controller = TextEditingController();

    // Empty text and inactive search -> warning snackbar only.
    onClick(context, product, controller);
    await tester.pump();
    expect(find.text('Type something to search for products'), findsOneWidget);
    expect(product.calls, isEmpty);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();

    // Start a search: trimmed text, request then toggle.
    controller.text = '  gloves  ';
    onClick(context, product, controller);
    await tester.pump();
    expect(product.calls, ['set:gloves', 'get:gloves:1', 'toggle']);
    expect(product.searchText, 'gloves');
    expect(product.isSearchActive, isTrue);

    // Close the search: clear text, clear query, toggle, refresh with empty query.
    product.calls.clear();
    controller.text = 'gloves';
    onClick(context, product, controller);
    await tester.pump();
    expect(controller.text, '');
    expect(product.calls, ['set:', 'toggle', 'get::1']);

    // While loading nothing happens.
    product.calls.clear();
    product.isSearchLoading = true;
    product.isSearchActive = false;
    controller.text = 'x';
    onClick(context, product, controller);
    await tester.pump();
    expect(product.calls, isEmpty);
  });
}
