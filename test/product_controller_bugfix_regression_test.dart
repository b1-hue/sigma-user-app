import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_sixvalley_ecommerce/common/enums/data_source_enum.dart';
import 'package:flutter_sixvalley_ecommerce/data/model/api_response.dart';
import 'package:flutter_sixvalley_ecommerce/features/product/controllers/product_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/product/domain/services/product_service_interface.dart';
import 'package:flutter_sixvalley_ecommerce/features/product/enums/product_type.dart';

class _RegressionProductService implements ProductServiceInterface {
  final List<Map<String, Object?>> productModelCalls = [];
  final List<Map<String, Object?>> mostSearchingCalls = [];
  Response<dynamic> Function(int offset, ProductType type)? onClientProductModel;
  Response<dynamic> Function(int offset)? onMostSearching;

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
    return ApiResponseModel<T>.withSuccess(
        onClientProductModel!(offset, productType) as T);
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
    return ApiResponseModel<T>.withSuccess(onMostSearching!(offset) as T);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Response<dynamic> _ok(dynamic data) => Response<dynamic>(
      requestOptions: RequestOptions(path: '/products'),
      statusCode: 200,
      data: data,
      headers: Headers.fromMap({
        'content-type': ['application/json'],
      }),
    );

Map<String, dynamic> _listing({
  required List<Map<String, dynamic>> products,
  int totalSize = 2,
  int offset = 1,
}) =>
    {
      'total_size': totalSize,
      'limit': 20,
      'offset': offset,
      'products': products,
    };

Future<void> _flush() => Future<void>.delayed(Duration.zero);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('getAllProductModelByType later pages request the requested product type',
      () async {
    final service = _RegressionProductService();
    service.onClientProductModel = (offset, type) => _ok(
          _listing(
            products: [
              {'id': offset, 'name': offset == 1 ? 'First' : 'Second'},
            ],
            totalSize: 2,
            offset: offset,
          ),
        );
    final controller = ProductController(productServiceInterface: service);
    addTearDown(controller.dispose);

    await controller.getAllProductModelByType(
      offset: 1,
      type: ProductType.featuredProduct,
      isUpdate: false,
    );
    await _flush();

    await controller.getAllProductModelByType(
      offset: 2,
      type: ProductType.featuredProduct,
    );

    expect(service.productModelCalls.last, {
      'offset': 2,
      'productType': ProductType.featuredProduct,
      'source': DataSourceEnum.client,
    });
    expect(controller.allProductModel!.products!.map((p) => p.name),
        ['First', 'Second']);
  });

  test('getJustForYouProduct keeps parsed products from the client response',
      () async {
    final service = _RegressionProductService();
    service.onClientProductModel = (offset, type) => _ok(
          _listing(
            products: [
              {'id': 1, 'name': 'Just One', 'unit_price': 10},
              {'id': 2, 'name': 'Just Two', 'unit_price': 20},
            ],
            totalSize: 2,
            offset: 1,
          ),
        );
    final controller = ProductController(productServiceInterface: service);
    addTearDown(controller.dispose);

    await controller.getJustForYouProduct(1);
    await _flush();

    expect(controller.justForYouProductModel, isNotNull);
    expect(controller.justForYouProductModel!.products!.map((p) => p.name),
        ['Just One', 'Just Two']);
    expect(controller.justForYouProductModel!.totalSize, 2);
    expect(controller.justForYouProductModel!.offset, 1);
  });

  test('getMostSearchingProduct keeps parsed products from the client response',
      () async {
    final service = _RegressionProductService();
    service.onMostSearching = (offset) => _ok(
          _listing(
            products: [
              {'id': 7, 'name': 'Most One', 'unit_price': 15},
            ],
            totalSize: 1,
            offset: 1,
          ),
        );
    final controller = ProductController(productServiceInterface: service);
    addTearDown(controller.dispose);

    await controller.getMostSearchingProduct(1);
    await _flush();

    expect(controller.mostSearchingProduct, isNotNull);
    expect(controller.mostSearchingProduct!.products!.map((p) => p.name),
        ['Most One']);
    expect(controller.mostSearchingProduct!.totalSize, 1);
    expect(controller.mostSearchingProduct!.offset, 1);
  });
}
