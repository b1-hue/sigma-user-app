import 'package:dio/dio.dart';
import 'package:flutter/material.dart' show RangeValues;
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_sixvalley_ecommerce/data/model/api_response.dart';
import 'package:flutter_sixvalley_ecommerce/features/product/domain/models/product_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/search_product/controllers/search_product_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/search_product/domain/services/search_product_service_interface.dart';

class _FakeSearchService implements SearchProductServiceInterface {
  final List<Map<String, Object?>> searchCalls = [];
  final List<String> saveCalls = [];
  final List<String?> authorSlugs = [];
  final List<String?> publishingSlugs = [];
  int clearSavedCalls = 0;

  ApiResponseModel? searchResponse;
  ApiResponseModel? suggestionResponse;
  ApiResponseModel? authorResponse;
  ApiResponseModel? publishingResponse;
  List<String> savedNames = [];
  bool? clearSavedResult;
  void Function()? onSearchRequest;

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
    searchCalls.add({
      'query': query,
      'categoryIds': categoryIds,
      'brandIds': brandIds,
      'authorIds': authorIds,
      'publishingIds': publishingIds,
      'sort': sort,
      'priceMin': priceMin,
      'priceMax': priceMax,
      'offset': offset,
      'productType': productType,
    });
    onSearchRequest?.call();
    return searchResponse!;
  }

  @override
  Future<dynamic> getSearchProductName(String name) async {
    return suggestionResponse!;
  }

  @override
  Future<dynamic> saveSearchProductName(String searchAddress) async {
    saveCalls.add(searchAddress);
    savedNames.add(searchAddress);
  }

  @override
  List<String> getSavedSearchProductName() => List<String>.from(savedNames);

  @override
  Future<bool> clearSavedSearchProductName() async {
    clearSavedCalls++;
    savedNames.clear();
    return clearSavedResult ?? true;
  }

  @override
  Future<dynamic> getAuthorList(String? slug) async {
    authorSlugs.add(slug);
    return authorResponse!;
  }

  @override
  Future<dynamic> getPublishingHouse(String? slug) async {
    publishingSlugs.add(slug);
    return publishingResponse!;
  }
}

Response<dynamic> _response(String path, dynamic data, {int statusCode = 200}) {
  return Response<dynamic>(
    requestOptions: RequestOptions(path: path),
    statusCode: statusCode,
    data: data,
    headers: Headers.fromMap({
      'content-type': ['application/json'],
    }),
  );
}

ApiResponseModel _ok(String path, dynamic data) =>
    ApiResponseModel.withSuccess(_response(path, data));

ApiResponseModel _error(String path, {int statusCode = 500}) =>
    ApiResponseModel.withError(
      'fail',
      responseValue: _response(path, {'message': 'fail'}, statusCode: statusCode),
    );

Map<String, dynamic> _searchData({
  int totalSize = 2,
  int limit = 20,
  int offset = 1,
  num? minPrice = 5,
  num? maxPrice = 50,
  List<Map<String, dynamic>>? products,
}) =>
    {
      if (totalSize >= 0) 'total_size': totalSize,
      'limit': limit,
      'offset': offset,
      if (minPrice != null) 'min_price': minPrice,
      if (maxPrice != null) 'max_price': maxPrice,
      if (products != null) 'products': products,
    };

ProductModel _existingModel() => ProductModel(
      totalSize: 1,
      offset: 1,
      products: [
        Product(id: 1, name: 'Existing', unitPrice: 10),
      ],
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late _FakeSearchService service;
  late SearchProductController controller;
  late int notifications;

  setUp(() {
    service = _FakeSearchService();
    controller = SearchProductController(searchProductServiceInterface: service);
    notifications = 0;
    controller.addListener(() => notifications++);
  });

  tearDown(() {
    controller.dispose();
  });

  group('searchProduct', () {
    test('first page loads products, price bounds and query text', () async {
      service.searchResponse = _ok(
        '/filter',
        _searchData(products: [
          {'id': 11, 'name': 'P1'},
          {'id': 12, 'name': 'P2'},
        ]),
      );
      controller.searchController.text = 'old';
      bool? loadingDuringRequest;
      service.onSearchRequest = () {
        loadingDuringRequest = controller.isLoading;
      };

      await controller.searchProduct(query: 'monitor', offset: 1);

      expect(loadingDuringRequest, isTrue);
      expect(controller.searchController.text, 'monitor');
      expect(notifications, 3);
      expect(controller.isLoading, isFalse);
      expect(service.searchCalls.single, {
        'query': 'monitor',
        'categoryIds': null,
        'brandIds': null,
        'authorIds': null,
        'publishingIds': null,
        'sort': null,
        'priceMin': null,
        'priceMax': null,
        'offset': 1,
        'productType': 'all',
      });
      expect(controller.searchedProduct, isNotNull);
      expect(controller.searchedProduct!.totalSize, 2);
      expect(controller.searchedProduct!.limit, 20);
      expect(controller.searchedProduct!.offset, 1);
      expect(
        controller.searchedProduct!.products!.map((p) => p.name),
        ['P1', 'P2'],
      );
      expect(controller.minFilterValue, 5.0);
      expect(controller.maxFilterValue, 50.0);
      expect(controller.minPrice, '5.0');
      expect(controller.maxPrice, '50.0');
    });

    test('first page notification sequence exposes loading transitions', () async {
      service.searchResponse = _ok(
        '/filter',
        _searchData(products: [
          {'id': 11, 'name': 'P1'},
        ]),
      );
      final states = <bool>[];
      controller.addListener(() => states.add(controller.isLoading));

      await controller.searchProduct(query: 'x', offset: 1);

      expect(states, [true, false, false]);
    });

    test('later page does not set loading flag', () async {
      service.searchResponse = _ok(
        '/filter',
        _searchData(products: [
          {'id': 11, 'name': 'P1'},
        ]),
      );
      await controller.searchProduct(query: 'x', offset: 1);
      bool? loadingDuringRequest;
      service.onSearchRequest = () {
        loadingDuringRequest = controller.isLoading;
      };

      await controller.searchProduct(query: 'x', offset: 2);

      expect(loadingDuringRequest, isFalse);
    });

    test('priceMin and priceMax override response bounds and tolerate invalid text', () async {
      service.searchResponse = _ok(
        '/filter',
        _searchData(products: [
          {'id': 11, 'name': 'P1'},
        ]),
      );

      await controller.searchProduct(
        query: 'monitor',
        priceMin: '12.5',
        priceMax: 'abc',
        offset: 1,
      );

      expect(controller.minPrice, '12.5');
      expect(controller.minFilterValue, 12.5);
      expect(controller.maxPrice, 'abc');
      expect(controller.maxFilterValue, 0.0);

      await controller.searchProduct(
        query: 'monitor',
        priceMin: '',
        priceMax: '40',
        offset: 1,
      );

      expect(controller.minPrice, '5.0');
      expect(controller.minFilterValue, 5.0);
      expect(controller.maxPrice, '40');
      expect(controller.maxFilterValue, 40.0);
    });

    test('empty query leaves searchController text untouched', () async {
      service.searchResponse = _ok(
        '/filter',
        _searchData(totalSize: 0, products: []),
      );
      controller.searchController.text = 'typed';

      await controller.searchProduct(query: '', offset: 1);

      expect(controller.searchController.text, 'typed');
      expect(controller.searchedProduct, isNotNull);
      expect(controller.searchedProduct!.products, isEmpty);
      expect(controller.searchedProduct!.totalSize, 0);
    });

    test('missing products list clears searchedProduct and keeps previous price filters', () async {
      controller.searchedProduct = _existingModel();
      controller.minFilterValue = 77;
      controller.maxFilterValue = 88;
      service.searchResponse = _ok('/filter', _searchData(totalSize: 0));

      await controller.searchProduct(query: 'x', offset: 1);

      expect(controller.searchedProduct, isNull);
      expect(controller.minFilterValue, 77);
      expect(controller.maxFilterValue, 88);
      expect(notifications, 3);
      expect(controller.isLoading, isFalse);
    });

    test('later pages append products and update offset and totalSize', () async {
      service.searchResponse = _ok(
        '/filter',
        _searchData(
          totalSize: 3,
          offset: 1,
          products: [
            {'id': 1, 'name': 'P1'},
            {'id': 2, 'name': 'P2'},
          ],
        ),
      );
      await controller.searchProduct(query: 'monitor', offset: 1);
      notifications = 0;
      controller.searchController.text = 'stale';

      service.searchResponse = _ok(
        '/filter',
        _searchData(
          totalSize: 3,
          offset: 2,
          products: [
            {'id': 3, 'name': 'P3'},
          ],
        ),
      );
      await controller.searchProduct(query: 'monitor v2', offset: 2);

      expect(notifications, 1);
      expect(controller.searchController.text, 'monitor v2');
      expect(
        controller.searchedProduct!.products!.map((p) => p.name),
        ['P1', 'P2', 'P3'],
      );
      expect(controller.searchedProduct!.offset, 2);
      expect(controller.searchedProduct!.totalSize, 3);
      expect(service.searchCalls.last['offset'], 2);
      expect(service.searchCalls.last['productType'], 'all');
      expect(controller.isLoading, isFalse);
    });

    test('later page without an existing model does not crash', () async {
      service.searchResponse = _ok(
        '/filter',
        _searchData(products: [
          {'id': 3, 'name': 'P3'},
        ]),
      );

      await controller.searchProduct(query: 'monitor', offset: 2);

      expect(controller.searchedProduct, isNull);
      expect(notifications, 1);
      expect(controller.isLoading, isFalse);
    });

    test('product type index maps to all, physical and digital', () async {
      service.searchResponse = _ok(
        '/filter',
        _searchData(totalSize: 0, products: []),
      );

      controller.setProductTypeIndex(1, false);
      await controller.searchProduct(query: 'x', offset: 1);
      expect(service.searchCalls.last['productType'], 'physical');

      controller.setProductTypeIndex(2, false);
      await controller.searchProduct(query: 'x', offset: 1);
      expect(service.searchCalls.last['productType'], 'digital');

      controller.setProductTypeIndex(0, false);
      await controller.searchProduct(query: 'x', offset: 1);
      expect(service.searchCalls.last['productType'], 'all');

      notifications = 0;
      controller.setProductTypeIndex(2, true);
      expect(controller.productTypeIndex, 2);
      expect(notifications, 1);
      controller.setProductTypeIndex(0, false);
      expect(notifications, 1);
      expect(controller.productTypeIndex, 0);
    });

    test('http error first page clears loading while keeping old model', () async {
      final previous = _existingModel();
      controller.searchedProduct = previous;
      service.searchResponse = _error('/filter');
      final states = <bool>[];
      controller.addListener(() => states.add(controller.isLoading));

      await controller.searchProduct(query: 'x', offset: 1);

      expect(states, [true, false]);
      expect(notifications, 2);
      expect(controller.isLoading, isFalse);
      expect(controller.searchedProduct, same(previous));
    });

    test('network error without response clears loading on first and later pages', () async {
      controller.searchedProduct = null;
      service.searchResponse = ApiResponseModel.withError('network');
      await controller.searchProduct(query: 'x', offset: 1);
      expect(controller.isLoading, isFalse);
      expect(notifications, 2);

      notifications = 0;
      await controller.searchProduct(query: 'x', offset: 3);
      expect(notifications, 1);
      expect(controller.isLoading, isFalse);
    });

    test('page two error notifies once', () async {
      service.searchResponse = _error('/filter');
      await controller.searchProduct(query: 'x', offset: 2);
      expect(notifications, 1);
      expect(controller.isLoading, isFalse);
    });
  });

  group('filter state', () {
    test('setFilterApply updates flags and clears stored prices only when both filters are true', () async {
      service.searchResponse = _ok(
        '/filter',
        _searchData(products: [
          {'id': 1, 'name': 'P1'},
        ]),
      );
      await controller.searchProduct(query: 'x', offset: 1);
      expect(controller.minPrice, '5.0');
      expect(controller.maxPrice, '50.0');
      notifications = 0;

      controller.setFilterApply(isFiltered: true, isUpdate: false);
      expect(controller.isFilterApplied, isTrue);
      expect(controller.isSortingApplied, isFalse);
      expect(notifications, 0);

      controller.setFilterApply(isSorted: true);
      expect(controller.isSortingApplied, isTrue);
      expect(notifications, 1);
      expect(controller.minPrice, '5.0');
      expect(controller.maxPrice, '50.0');

      controller.setFilterApply(isFiltered: true, isSorted: false);
      expect(controller.minPrice, '5.0');
      expect(controller.maxPrice, '50.0');
      expect(notifications, 2);

      controller.setFilterApply(isFiltered: true, isSorted: true);
      expect(controller.minPrice, isNull);
      expect(controller.maxPrice, isNull);
      expect(controller.isFilterApplied, isTrue);
      expect(controller.isSortingApplied, isTrue);
      expect(notifications, 3);
    });

    test('setFilterApply clears prices without notifying when isUpdate is false', () async {
      service.searchResponse = _ok(
        '/filter',
        _searchData(products: [
          {'id': 1, 'name': 'P1'},
        ]),
      );
      await controller.searchProduct(query: 'x', offset: 1);
      notifications = 0;

      controller.setFilterApply(
        isFiltered: true,
        isSorted: true,
        isUpdate: false,
      );

      expect(controller.minPrice, isNull);
      expect(controller.maxPrice, isNull);
      expect(notifications, 0);
    });

    test('setFilterIndex maps all sort options and keeps previous on unknown index', () {
      final expected = {
        0: 'default',
        1: 'latest',
        2: 'a-z',
        3: 'z-a',
        4: 'low-high',
        5: 'high-low',
      };
      for (final entry in expected.entries) {
        controller.setFilterIndex(entry.key);
        expect(controller.filterIndex, entry.key);
        expect(controller.sortText, entry.value);
        expect(notifications, entry.key + 1);
      }

      controller.setFilterIndex(9);
      expect(controller.filterIndex, 9);
      expect(controller.sortText, 'high-low');
      expect(notifications, 7);
    });

    test('setMinMaxPriceForFilter and setFilterValue update values', () {
      controller.setMinMaxPriceForFilter(const RangeValues(15, 90));
      expect(controller.minPriceForFilter, 15);
      expect(controller.maxPriceForFilter, 90);
      expect(notifications, 1);

      controller.setFilterValue(12, 34);
      expect(controller.minFilterValue, 12);
      expect(controller.maxFilterValue, 34);
      expect(notifications, 1);
    });

    test('cleanSearchProduct resets model and price values with optional notify', () {
      controller.searchedProduct = _existingModel();
      controller.minFilterValue = 5;
      controller.maxFilterValue = 9;

      controller.cleanSearchProduct();
      expect(controller.searchedProduct, isNull);
      expect(controller.minFilterValue, 0);
      expect(controller.maxFilterValue, 0);
      expect(controller.isClear, isTrue);
      expect(notifications, 0);

      controller.cleanSearchProduct(notify: true);
      expect(notifications, 1);
    });

    test('setInitialFilerData resets only filter index', () {
      controller.setFilterIndex(2);
      expect(controller.filterIndex, 2);
      expect(controller.sortText, 'a-z');
      notifications = 0;

      controller.setInitialFilerData();
      expect(controller.filterIndex, 0);
      expect(controller.sortText, 'a-z');
      expect(notifications, 0);
    });
  });

  group('search history', () {
    test('init, save, remove and clear history keep service and memory in sync', () {
      service.savedNames = ['old1', 'old2'];
      controller.initHistoryList();
      expect(controller.historyList, ['old1', 'old2']);
      expect(notifications, 0);

      controller.saveSearchAddress('new');
      expect(service.saveCalls, ['new']);
      expect(controller.historyList, ['old1', 'old2', 'new']);
      expect(notifications, 1);

      controller.saveSearchAddress('new');
      expect(service.saveCalls, ['new', 'new']);
      expect(controller.historyList, ['old1', 'old2', 'new']);
      expect(notifications, 2);

      controller.removeSearchAddress(1);
      expect(service.clearSavedCalls, 1);
      expect(service.saveCalls, ['new', 'new', 'old1', 'new']);
      expect(controller.historyList, ['old1', 'new']);
      expect(notifications, 3);

      controller.clearSearchAddress();
      expect(service.clearSavedCalls, 2);
      expect(controller.historyList, isEmpty);
      expect(notifications, 4);
    });
  });

  group('suggestions, authors and publishing houses', () {
    test('suggestion list updates names and ids on success only', () async {
      service.suggestionResponse = _ok('/suggest', {
        'products': [
          {'id': 1, 'name': 'Alpha'},
          {'id': 2, 'name': 'Beta'},
        ],
      });
      await controller.getSuggestionProductName('a');
      expect(controller.nameList, ['Alpha', 'Beta']);
      expect(controller.idList, [1, 2]);
      expect(controller.suggestionModel!.products, hasLength(2));
      expect(notifications, 1);

      notifications = 0;
      service.suggestionResponse = _ok('/suggest', {'products': []});
      await controller.getSuggestionProductName('b');
      expect(controller.nameList, isEmpty);
      expect(controller.idList, isEmpty);
      expect(notifications, 1);

      notifications = 0;
      service.suggestionResponse = _error('/suggest');
      await controller.getSuggestionProductName('c');
      expect(controller.nameList, isEmpty);
      expect(controller.idList, isEmpty);
      expect(notifications, 1);
    });

    test('author list selection toggles ids exactly once', () async {
      service.authorResponse = _ok('/authors', [
        {'id': 501, 'name': 'Dr. Ahmed'},
        {'id': 502, 'name': 'Dr. Mona'},
      ]);
      await controller.getAuthorList('slug-a');
      expect(service.authorSlugs, ['slug-a']);
      expect(controller.authorsList!.map((a) => a.name), ['Dr. Ahmed', 'Dr. Mona']);
      expect(controller.authorsList!.every((a) => a.isChecked == false), isTrue);
      expect(notifications, 1);

      notifications = 0;
      controller.checkedToggleAuthors(0);
      expect(controller.authorsList![0].isChecked, isTrue);
      expect(controller.selectedAuthorIds, [501]);
      expect(notifications, 1);

      controller.checkedToggleAuthors(0);
      expect(controller.authorsList![0].isChecked, isFalse);
      expect(controller.selectedAuthorIds, isEmpty);

      controller.checkedToggleAuthors(1);
      expect(controller.authorsList![1].isChecked, isTrue);
      expect(controller.selectedAuthorIds, [502]);
      expect(notifications, 3);

      notifications = 0;
      service.authorResponse = _error('/authors');
      await controller.getAuthorList(null);
      expect(controller.authorsList, hasLength(2));
      expect(controller.selectedAuthorIds, [502]);
      expect(notifications, 1);
    });

    test('publishing house selection supports reset when coming from home page', () async {
      service.publishingResponse = _ok('/publishers', [
        {'id': 601, 'name': 'Sigma Press'},
        {'id': 602, 'name': 'Care Press'},
      ]);
      await controller.getPublishingHouseList('slug-p');
      expect(service.publishingSlugs, ['slug-p']);
      expect(controller.publishingHouseList!.map((p) => p.name),
          ['Sigma Press', 'Care Press']);
      expect(notifications, 1);

      notifications = 0;
      controller.checkedTogglePublishingHouse(0);
      expect(controller.publishingHouseList![0].isChecked, isTrue);
      expect(controller.publishingHouseIds, [601]);

      controller.checkedTogglePublishingHouse(1);
      expect(controller.publishingHouseList![1].isChecked, isTrue);
      expect(controller.publishingHouseIds, [601, 602]);
      expect(notifications, 2);

      notifications = 0;
      controller.checkedTogglePublishingHouse(0, fromHomePage: true);
      expect(controller.publishingHouseList![0].isChecked, isTrue);
      expect(controller.publishingHouseList![1].isChecked, isFalse);
      expect(controller.publishingHouseIds, [601]);
      expect(notifications, 1);

      controller.checkedTogglePublishingHouse(1);
      expect(controller.publishingHouseIds, [601, 602]);

      notifications = 0;
      service.publishingResponse = _error('/publishers');
      await controller.getPublishingHouseList(null);
      expect(controller.publishingHouseList, hasLength(2));
      expect(notifications, 1);
    });

    test('resetChecked reloads both lists with null slug', () async {
      service.authorResponse = _ok('/authors', [
        {'id': 701, 'name': 'Fresh Author'},
      ]);
      service.publishingResponse = _ok('/publishers', [
        {'id': 702, 'name': 'Fresh House'},
      ]);

      await controller.resetChecked();

      expect(service.authorSlugs, [null]);
      expect(service.publishingSlugs, [null]);
      expect(controller.authorsList!.single.id, 701);
      expect(controller.publishingHouseList!.single.id, 702);
    });
  });
}
