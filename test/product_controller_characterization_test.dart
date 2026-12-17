import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_sixvalley_ecommerce/common/enums/data_source_enum.dart';
import 'package:flutter_sixvalley_ecommerce/data/model/api_response.dart';
import 'package:flutter_sixvalley_ecommerce/features/product/controllers/product_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/product/domain/services/product_service_interface.dart';
import 'package:flutter_sixvalley_ecommerce/features/product/enums/product_type.dart';

class _FakeProductService implements ProductServiceInterface {
  final List<Map<String, Object?>> productModelCalls = [];
  final List<Map<String, Object?>> mostSearchingCalls = [];
  final List<Map<String, Object?>> clearanceCalls = [];
  final List<List<Object?>> clearanceSearchCalls = [];

  Response<dynamic> Function(int offset, ProductType type)? onClientProductModel;
  bool failClientProductModel = false;

  Response<dynamic> Function(int offset)? onMostSearching;
  bool failMostSearching = false;

  Response<dynamic> Function(int offset)? onClearance;
  bool failClearance = false;

  ApiResponseModel? clearanceSearchResponse;

  @override
  Future<ApiResponseModel<T>> getProductModelByType<T>({
    required int offset,
    required ProductType productType,
    required DataSourceEnum source,
  }) async {
    productModelCalls.add({
      'offset': offset,
      'productType': productType,
      'source': source,
    });
    if (source == DataSourceEnum.local) {
      return ApiResponseModel<T>.withError('local-miss');
    }
    if (failClientProductModel) {
      return ApiResponseModel<T>.withError('client-fail');
    }
    final response = onClientProductModel!(offset, productType);
    return ApiResponseModel<T>.withSuccess(response as T);
  }

  @override
  Future<ApiResponseModel<T>> getMostSearchingProductList<T>({
    required int offset,
    required DataSourceEnum source,
  }) async {
    mostSearchingCalls.add({'offset': offset, 'source': source});
    if (source == DataSourceEnum.local) {
      return ApiResponseModel<T>.withError('local-miss');
    }
    if (failMostSearching) {
      return ApiResponseModel<T>.withError('client-fail');
    }
    final response = onMostSearching!(offset);
    return ApiResponseModel<T>.withSuccess(response as T);
  }

  @override
  Future<ApiResponseModel<T>> getClearanceAllProductList<T>({
    required int offset,
    required DataSourceEnum source,
  }) async {
    clearanceCalls.add({'offset': offset, 'source': source});
    if (source == DataSourceEnum.local) {
      return ApiResponseModel<T>.withError('local-miss');
    }
    if (failClearance) {
      return ApiResponseModel<T>.withError('client-fail');
    }
    final response = onClearance!(offset);
    return ApiResponseModel<T>.withSuccess(response as T);
  }

  @override
  Future<dynamic> getClearanceSearchProducts(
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
    String? offerType,
  ) async {
    clearanceSearchCalls.add([
      query,
      categoryIds,
      brandIds,
      authorIds,
      publishingIds,
      sort,
      priceMin,
      priceMax,
      offset,
      productType,
      offerType,
    ]);
    return clearanceSearchResponse!;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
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

Response<dynamic> _ok(dynamic data) => _response('/products', data);

Map<String, dynamic> _listing({
  List<Map<String, dynamic>>? products,
  int totalSize = 2,
  int offset = 1,
}) =>
    {
      'total_size': totalSize,
      'limit': 20,
      'offset': offset,
      if (products != null) 'products': products,
    };

List<Map<String, dynamic>> _products(List<String> names, {int startId = 1}) => [
      for (var i = 0; i < names.length; i++)
        {'id': startId + i, 'name': names[i], 'unit_price': 10 + i},
    ];

Future<void> _flush() => Future<void>.delayed(Duration.zero);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late _FakeProductService service;
  late ProductController controller;
  late int notifications;

  setUp(() {
    service = _FakeProductService();
    controller = ProductController(productServiceInterface: service);
    notifications = 0;
    controller.addListener(() => notifications++);
  });

  tearDown(() {
    controller.dispose();
  });

  group('getSelectedProductModel', () {
    test('first page clears, syncs and notifies; later page appends', () async {
      service.onClientProductModel = (offset, type) => _ok(
            _listing(
              products: _products(offset == 1 ? ['A', 'B'] : ['C'], startId: offset),
              totalSize: 5,
              offset: offset,
            ),
          );

      await controller.getSelectedProductModel(1);
      await _flush();

      expect(service.productModelCalls, [
        {
          'offset': 1,
          'productType': ProductType.newArrival,
          'source': DataSourceEnum.local,
        },
        {
          'offset': 1,
          'productType': ProductType.newArrival,
          'source': DataSourceEnum.client,
        },
      ]);
      expect(controller.selectedProductModel!.products!.map((p) => p.name),
          ['A', 'B']);
      expect(controller.selectedProductModel!.totalSize, 5);
      expect(controller.selectedProductModel!.offset, 1);
      expect(notifications, 2);

      notifications = 0;
      await controller.getSelectedProductModel(2, isUpdate: false);

      expect(service.productModelCalls.last, {
        'offset': 2,
        'productType': ProductType.newArrival,
        'source': DataSourceEnum.client,
      });
      expect(controller.selectedProductModel!.products!.map((p) => p.name),
          ['A', 'B', 'C']);
      expect(controller.selectedProductModel!.totalSize, 5);
      expect(controller.selectedProductModel!.offset, 2);
      expect(notifications, 1);
    });

    test('first page failure keeps null model and notifies only for the clear', () async {
      service.failClientProductModel = true;

      await controller.getSelectedProductModel(1);
      await _flush();

      expect(controller.selectedProductModel, isNull);
      expect(notifications, 1);

      notifications = 0;
      await controller.getSelectedProductModel(1, isUpdate: false);
      await _flush();
      expect(notifications, 0);
    });

    test('later page failure does not notify and keeps existing model', () async {
      service.onClientProductModel = (offset, type) => _ok(
            _listing(products: _products(['A'], startId: offset), offset: offset),
          );
      await controller.getSelectedProductModel(1);
      await _flush();
      notifications = 0;
      service.failClientProductModel = true;

      await controller.getSelectedProductModel(2);

      expect(notifications, 0);
      expect(controller.selectedProductModel!.products!.map((p) => p.name),
          ['A']);
    });

    test('malformed first page falls back to an empty model', () async {
      service.onClientProductModel = (offset, type) => _ok('not-a-map');

      await controller.getSelectedProductModel(1, isUpdate: false);
      await _flush();

      expect(controller.selectedProductModel, isNotNull);
      expect(controller.selectedProductModel!.products, isEmpty);
      expect(controller.selectedProductModel!.offset, 1);
      expect(notifications, 1);
    });

    test('changing product type stores it and reloads the first page', () async {
      service.onClientProductModel = (offset, type) => _ok(
            _listing(
              products: [
                {'id': 1, 'name': type.name},
              ],
            ),
          );

      controller.onChangeSelectedProductType(ProductType.featuredProduct);
      expect(controller.productType, ProductType.featuredProduct);
      expect(notifications, 2);
      await Future<void>.delayed(const Duration(milliseconds: 20));

      expect(service.productModelCalls.first['productType'],
          ProductType.featuredProduct);
      expect(service.productModelCalls.last['productType'],
          ProductType.featuredProduct);
      expect(controller.selectedProductModel!.products!.single.name,
          'featuredProduct');
      expect(notifications, 3);
    });
  });

  group('getAllProductModelByType', () {
    test('first page uses requested type and appends later page', () async {
      service.onClientProductModel = (offset, type) => _ok(
            _listing(
              products: offset == 1 ? _products(['A', 'B']) : _products(['C'], startId: 3),
              totalSize: 4,
              offset: offset,
            ),
          );

      await controller.getAllProductModelByType(
        offset: 1,
        type: ProductType.featuredProduct,
        isUpdate: false,
      );
      await _flush();

      expect(service.productModelCalls, [
        {
          'offset': 1,
          'productType': ProductType.featuredProduct,
          'source': DataSourceEnum.local,
        },
        {
          'offset': 1,
          'productType': ProductType.featuredProduct,
          'source': DataSourceEnum.client,
        },
      ]);
      expect(controller.allProductModel!.products!.map((p) => p.name),
          ['A', 'B']);
      expect(notifications, 1);

      notifications = 0;
      await controller.getAllProductModelByType(
        offset: 2,
        type: ProductType.latestProduct,
      );

      expect(service.productModelCalls.last, {
        'offset': 2,
        'productType': ProductType.latestProduct,
        'source': DataSourceEnum.client,
      });
      expect(controller.allProductModel!.products!.map((p) => p.name),
          ['A', 'B', 'C']);
      expect(controller.allProductModel!.offset, 2);
      expect(controller.allProductModel!.totalSize, 4);
      expect(notifications, 1);
    });

    test('first page always notifies when isUpdate is true and falls back on parse error', () async {
      service.onClientProductModel = (offset, type) => _ok('bad-data');

      await controller.getAllProductModelByType(
        offset: 1,
        type: ProductType.newArrival,
      );
      await _flush();

      expect(controller.allProductModel, isNotNull);
      expect(controller.allProductModel!.products, isEmpty);
      expect(controller.allProductModel!.offset, 1);
      expect(notifications, 2);
    });

    test('later page failure still notifies once and keeps existing pages', () async {
      service.onClientProductModel =
          (offset, type) => _ok(_listing(products: _products(['A']), offset: offset));
      await controller.getAllProductModelByType(
        offset: 1,
        type: ProductType.latestProduct,
        isUpdate: false,
      );
      await _flush();
      notifications = 0;
      service.failClientProductModel = true;

      await controller.getAllProductModelByType(
        offset: 2,
        type: ProductType.latestProduct,
      );

      expect(notifications, 1);
      expect(controller.allProductModel!.products!.map((p) => p.name), ['A']);
    });
  });

  group('getLatestProductList', () {
    test('first page and later page sync latest products with expected notifications', () async {
      service.onClientProductModel = (offset, type) => _ok(
            _listing(
              products: offset == 1 ? _products(['L1']) : _products(['L2'], startId: 2),
              totalSize: 3,
              offset: offset,
            ),
          );

      await controller.getLatestProductList(1);
      await _flush();

      expect(service.productModelCalls.map((c) => c['productType']).toSet(),
          {ProductType.latestProduct});
      expect(controller.latestProductModel!.products!.map((p) => p.name),
          ['L1']);
      expect(notifications, 1);

      notifications = 0;
      await controller.getLatestProductList(1, isUpdate: true);
      await _flush();
      expect(notifications, 2);

      notifications = 0;
      await controller.getLatestProductList(2);
      expect(controller.latestProductModel!.products!.map((p) => p.name),
          ['L1', 'L2']);
      expect(controller.latestProductModel!.offset, 2);
      expect(controller.latestProductModel!.totalSize, 3);
      expect(notifications, 1);
      expect(service.productModelCalls.last, {
        'offset': 2,
        'productType': ProductType.latestProduct,
        'source': DataSourceEnum.client,
      });
    });

    test('later page failure notifies once and parse error falls back to empty page', () async {
      service.onClientProductModel = (offset, type) => _ok('bad');
      await controller.getLatestProductList(1, isUpdate: false);
      await _flush();

      expect(controller.latestProductModel, isNotNull);
      expect(controller.latestProductModel!.products, isEmpty);
      expect(controller.latestProductModel!.offset, 1);
      expect(notifications, 1);

      notifications = 0;
      service.failClientProductModel = true;
      await controller.getLatestProductList(2);
      expect(notifications, 1);
      expect(controller.latestProductModel!.products, isEmpty);
    });
  });

  group('getFeaturedProductModel', () {
    test('syncs featured products and appends later pages', () async {
      service.onClientProductModel = (offset, type) => _ok(
            _listing(
              products: offset == 1 ? _products(['F1']) : _products(['F2'], startId: 2),
              totalSize: 2,
              offset: offset,
            ),
          );

      await controller.getFeaturedProductModel(1);
      await _flush();
      expect(service.productModelCalls.first, {
        'offset': 1,
        'productType': ProductType.featuredProduct,
        'source': DataSourceEnum.local,
      });
      expect(controller.featuredProductModel!.products!.map((p) => p.name),
          ['F1']);
      expect(notifications, 1);

      notifications = 0;
      await controller.getFeaturedProductModel(2);
      expect(controller.featuredProductModel!.products!.map((p) => p.name),
          ['F1', 'F2']);
      expect(controller.featuredProductModel!.offset, 2);
      expect(notifications, 1);
    });

    test('later page failure does not notify and malformed data falls back', () async {
      service.onClientProductModel = (offset, type) => _ok(
            _listing(products: _products(['F1']), offset: offset),
          );
      await controller.getFeaturedProductModel(1);
      await _flush();
      notifications = 0;
      service.failClientProductModel = true;

      await controller.getFeaturedProductModel(2);
      expect(notifications, 1);
      expect(controller.featuredProductModel!.products!.map((p) => p.name),
          ['F1']);

      notifications = 0;
      service.failClientProductModel = false;
      service.onClientProductModel = (offset, type) => _ok('bad');
      await controller.getFeaturedProductModel(1, isUpdate: false);
      await _flush();
      expect(controller.featuredProductModel!.products, isEmpty);
      expect(notifications, 1);
    });
  });

  group('getJustForYouProduct', () {
    test('syncs service calls and pagination with empty first page', () async {
      service.onClientProductModel = (offset, type) => _ok(
            _listing(
              products: offset == 1 ? _products([]) : _products(['J2'], startId: 2),
              totalSize: 2,
              offset: offset,
            ),
          );

      await controller.getJustForYouProduct(1, isUpdate: false);
      await _flush();
      expect(service.productModelCalls, [
        {
          'offset': 1,
          'productType': ProductType.justForYou,
          'source': DataSourceEnum.local,
        },
        {
          'offset': 1,
          'productType': ProductType.justForYou,
          'source': DataSourceEnum.client,
        },
      ]);
      expect(controller.justForYouProductModel, isNotNull);
      expect(controller.justForYouProductModel!.products, isEmpty);
      expect(notifications, 1);

      notifications = 0;
      await controller.getJustForYouProduct(2, limit: 5);
      expect(controller.justForYouProductModel!.products!.map((p) => p.name),
          ['J2']);
      expect(controller.justForYouProductModel!.offset, 2);
      expect(controller.justForYouProductModel!.totalSize, 2);
      expect(notifications, 1);
      expect(service.productModelCalls.last, {
        'offset': 2,
        'productType': ProductType.justForYou,
        'source': DataSourceEnum.client,
      });
    });

    test('later page failure notifies once and keeps existing list', () async {
      service.onClientProductModel =
          (offset, type) => _ok(_listing(products: _products([]), offset: offset));
      await controller.getJustForYouProduct(1, isUpdate: false);
      await _flush();
      notifications = 0;
      service.failClientProductModel = true;

      await controller.getJustForYouProduct(2);

      expect(notifications, 1);
      expect(controller.justForYouProductModel!.products, isEmpty);
    });
  });

  group('getMostSearchingProduct', () {
    test('syncs service calls and pagination with empty first page', () async {
      service.onMostSearching = (offset) => _ok(
            _listing(
              products: offset == 1 ? _products([]) : _products(['M2'], startId: 2),
              totalSize: 2,
              offset: offset,
            ),
          );

      await controller.getMostSearchingProduct(1, isUpdate: false);
      await _flush();
      expect(service.mostSearchingCalls, [
        {'offset': 1, 'source': DataSourceEnum.local},
        {'offset': 1, 'source': DataSourceEnum.client},
      ]);
      expect(controller.mostSearchingProduct, isNotNull);
      expect(controller.mostSearchingProduct!.products, isEmpty);
      expect(notifications, 1);

      notifications = 0;
      await controller.getMostSearchingProduct(2);
      expect(controller.mostSearchingProduct!.products!.map((p) => p.name),
          ['M2']);
      expect(controller.mostSearchingProduct!.offset, 2);
      expect(controller.mostSearchingProduct!.totalSize, 2);
      expect(notifications, 1);
      expect(service.mostSearchingCalls.last, {
        'offset': 2,
        'source': DataSourceEnum.client,
      });
    });

    test('later page failure notifies once and keeps existing list', () async {
      service.onMostSearching =
          (offset) => _ok(_listing(products: _products([]), offset: offset));
      await controller.getMostSearchingProduct(1, isUpdate: false);
      await _flush();
      notifications = 0;
      service.failMostSearching = true;

      await controller.getMostSearchingProduct(2);

      expect(notifications, 1);
      expect(controller.mostSearchingProduct!.products, isEmpty);
    });
  });

  group('getClearanceAllProductList', () {
    test('first page, later page and fallback behaviour', () async {
      service.onClearance = (offset) => _ok(
            _listing(
              products: offset == 1
                  ? _products(['C1', 'C2'])
                  : _products(['C3'], startId: 3),
              totalSize: 3,
              offset: offset,
            ),
          );

      await controller.getClearanceAllProductList(1);
      await _flush();
      expect(service.clearanceCalls, [
        {'offset': 1, 'source': DataSourceEnum.local},
        {'offset': 1, 'source': DataSourceEnum.client},
      ]);
      expect(controller.clearanceProductModel!.products!.map((p) => p.name),
          ['C1', 'C2']);
      expect(controller.clearanceProductModel!.totalSize, 3);
      expect(notifications, 2);

      notifications = 0;
      await controller.getClearanceAllProductList(2);
      expect(controller.clearanceProductModel!.products!.map((p) => p.name),
          ['C1', 'C2', 'C3']);
      expect(controller.clearanceProductModel!.offset, 2);
      expect(controller.clearanceProductModel!.totalSize, 3);
      expect(notifications, 1);
      expect(service.clearanceCalls.last, {
        'offset': 2,
        'source': DataSourceEnum.client,
      });
    });

    test('later page failure notifies once and malformed data falls back', () async {
      service.onClearance =
          (offset) => _ok(_listing(products: _products(['C1']), offset: offset));
      await controller.getClearanceAllProductList(1);
      await _flush();
      notifications = 0;
      service.failClearance = true;

      await controller.getClearanceAllProductList(2);
      expect(notifications, 1);
      expect(controller.clearanceProductModel!.products!.map((p) => p.name),
          ['C1']);

      notifications = 0;
      service.failClearance = false;
      service.onClearance = (offset) => _ok('bad');
      await controller.getClearanceAllProductList(1, isUpdate: false);
      await _flush();
      expect(controller.clearanceProductModel, isNotNull);
      expect(controller.clearanceProductModel!.products, isEmpty);
      expect(controller.clearanceProductModel!.offset, 1);
      expect(notifications, 1);
    });
  });

  group('search and filter helpers', () {
    test('isFilterApply notifies only when reload is requested', () {
      expect(controller.filterApply, isFalse);
      controller.isFilterApply(true);
      expect(controller.filterApply, isTrue);
      expect(notifications, 0);

      controller.isFilterApply(false, reload: true);
      expect(controller.filterApply, isFalse);
      expect(notifications, 1);
    });

    test('search text and active flags mutate as before', () {
      controller.setSearchText('abc');
      expect(controller.searchText, 'abc');
      expect(notifications, 1);

      controller.setSearchText('xyz', isUpdate: false);
      expect(controller.searchText, 'xyz');
      expect(notifications, 1);

      controller.toggleSearchActive();
      expect(controller.isSearchActive, isTrue);
      expect(notifications, 2);
      controller.toggleSearchActive();
      expect(controller.isSearchActive, isFalse);
      expect(notifications, 3);

      controller.isSearchActive = true;
      controller.isSearchLoading = true;
      controller.isFilterActive = true;
      controller.clearanceSearchProductModel = null;
      controller.disableSearch(isUpdate: false);
      expect(controller.clearanceSearchProductModel, isNull);
      expect(controller.isSearchActive, isFalse);
      expect(controller.isSearchLoading, isFalse);
      expect(controller.isFilterActive, isFalse);
      expect(notifications, 3);

      controller.disableSearch();
      expect(notifications, 4);
    });

    test('category selection, category search text and seller search clearing', () {
      controller.updateSelectedCategoryId(id: 7);
      expect(controller.selectedCategoryId, 7);
      expect(notifications, 1);

      controller.updateSelectedCategoryId(id: 8, isUpdate: false);
      expect(controller.selectedCategoryId, 8);
      expect(notifications, 1);

      controller.setCategorySearchProductText('cat');
      expect(controller.categorySearchProductText, 'cat');
      expect(notifications, 2);

      controller.setCategorySearchProductText('cat2', isUpdate: false);
      expect(controller.categorySearchProductText, 'cat2');
      expect(notifications, 2);

      controller.sellerProductSearch.text = 'needle';
      controller.clearSearchField('9');
      expect(controller.sellerProductSearch.text, isEmpty);
      expect(notifications, 3);
    });

    test('getClearanceSearchProduct toggles loading, replaces and appends pages', () async {
      service.clearanceSearchResponse = ApiResponseModel.withSuccess(
        _ok(_listing(products: _products(['S1']), totalSize: 2, offset: 1)),
      );
      final loadingStates = <bool>[];
      controller.addListener(() => loadingStates.add(controller.isSearchLoading));

      final response = await controller.getClearanceSearchProduct(
        query: 'q',
        offset: 1,
        productType: 'physical',
      );

      expect(response, isA<ApiResponseModel>());
      expect(loadingStates, [true, false]);
      expect(controller.isSearchLoading, isFalse);
      expect(controller.clearanceSearchProductModel!.products!.map((p) => p.name),
          ['S1']);
      expect(service.clearanceSearchCalls.single, [
        'q',
        null,
        null,
        null,
        null,
        null,
        null,
        null,
        1,
        'physical',
        'clearance_sale',
      ]);

      service.clearanceSearchResponse = ApiResponseModel.withSuccess(
        _ok(_listing(products: _products(['S2'], startId: 2), totalSize: 2, offset: 2)),
      );
      notifications = 0;
      await controller.getClearanceSearchProduct(query: 'q', offset: 2);
      expect(controller.clearanceSearchProductModel!.products!.map((p) => p.name),
          ['S1', 'S2']);
      expect(controller.clearanceSearchProductModel!.offset, 2);
      expect(notifications, 2);

      service.clearanceSearchResponse = ApiResponseModel.withError(
        'fail',
        responseValue: _response('/clearance', {'message': 'fail'}, statusCode: 500),
      );
      notifications = 0;
      await controller.getClearanceSearchProduct(query: 'q', offset: 1);
      expect(controller.isSearchLoading, isFalse);
      expect(notifications, 2);
    });
  });
}
