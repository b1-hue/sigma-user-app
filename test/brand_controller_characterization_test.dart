import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_sixvalley_ecommerce/common/enums/data_source_enum.dart';
import 'package:flutter_sixvalley_ecommerce/data/local/cache_response.dart';
import 'package:flutter_sixvalley_ecommerce/data/model/api_response.dart';
import 'package:flutter_sixvalley_ecommerce/features/brand/controllers/brand_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/brand/domain/repositories/brand_repository.dart';

class _FakeBrandRepo extends Fake implements BrandRepository {
  ApiResponseModel<CacheResponseData>? localResponse;
  ApiResponseModel<Response>? clientResponse;
  final List<String> calls = [];

  @override
  Future<ApiResponseModel<T>> getBrandList<T>(
      {int offset = 1, required DataSourceEnum source}) async {
    calls.add('$offset:${source.name}');
    if (source == DataSourceEnum.local) {
      return (localResponse ??
          ApiResponseModel<CacheResponseData>.withError(
              'no local')) as ApiResponseModel<T>;
    }
    return (clientResponse ??
        ApiResponseModel<Response>.withError('no client')) as ApiResponseModel<T>;
  }
}

Map<String, dynamic> _brandJson(int id, String name, int count) => {
      'id': id,
      'name': name,
      'brand_products_count': count,
    };

ApiResponseModel<CacheResponseData> _localSuccess(
    List<Map<String, dynamic>> brands) {
  return ApiResponseModel<CacheResponseData>.withSuccess(CacheResponseData(
    id: 1,
    endPoint: '/brands',
    header: '{}',
    response: jsonEncode({
      'total_size': brands.length,
      'limit': 24,
      'offset': 1,
      'brands': brands,
    }),
    isSuccess: true,
  ));
}

ApiResponseModel<Response> _clientSuccess(
    List<Map<String, dynamic>> brands,
    {int statusCode = 200,
    int offset = 1,
    int limit = 24}) {
  return ApiResponseModel<Response>.withSuccess(Response(
    requestOptions: RequestOptions(path: '/brands'),
    statusCode: statusCode,
    data: {
      'total_size': brands.length,
      'limit': limit,
      'offset': offset,
      'brands': brands,
    },
  ));
}

List<String> _names(List<dynamic>? brands) =>
    brands!.map<String>((b) => b.name as String).toList();

void main() {
  late _FakeBrandRepo repo;
  late BrandController controller;
  late int notifications;

  setUp(() {
    repo = _FakeBrandRepo();
    controller = BrandController(brandRepo: repo);
    notifications = 0;
    controller.addListener(() => notifications++);
  });

  test('starts empty with no loaded brand model', () {
    expect(controller.brandModel, isNull);
    expect(controller.brandList, isEmpty);
    expect(controller.brandListSorted, isNull);
    expect(controller.selectedBrandIds, isEmpty);
    expect(controller.isTopBrand, isTrue);
    expect(controller.isAZ, isFalse);
    expect(controller.isZA, isFalse);
  });

  test('first page syncs local then client and sorts by product count',
      () async {
    repo.localResponse =
        _localSuccess([_brandJson(1, 'Local A', 1)]);
    repo.clientResponse = _clientSuccess([
      _brandJson(2, 'Beta', 5),
      _brandJson(3, 'Alpha', 9),
      _brandJson(4, 'Gamma', 2),
    ]);

    await controller.getBrandList(offset: 1);

    expect(repo.calls, ['1:local', '1:client']);
    expect(controller.brandModel, isNotNull);
    expect(controller.brandModel!.totalSize, 3);
    expect(controller.brandModel!.limit, 24);
    expect(controller.brandModel!.offset, 1);
    expect(_names(controller.brandList), ['Beta', 'Alpha', 'Gamma']);
    expect(_names(controller.brandListSorted), ['Alpha', 'Beta', 'Gamma']);
    expect(controller.isTopBrand, isTrue);
    expect(controller.isAZ, isFalse);
    expect(controller.isZA, isFalse);
    // initial reset notify + (sort notify + explicit notify) for local and client
    expect(notifications, 5);
  });

  test('first page skips the initial notify when isUpdate is false', () async {
    repo.clientResponse = _clientSuccess([_brandJson(2, 'Beta', 5)]);

    await controller.getBrandList(offset: 1, isUpdate: false);

    expect(repo.calls, ['1:local', '1:client']);
    expect(_names(controller.brandList), ['Beta']);
    // no reset notify, local fails, client succeeds: sort notify + explicit notify
    expect(notifications, 2);
  });

  test('first page ignores failed local cache and applies client data', () async {
    repo.localResponse = ApiResponseModel<CacheResponseData>.withError('boom');
    repo.clientResponse = _clientSuccess([
      _brandJson(2, 'Beta', 5),
      _brandJson(3, 'Alpha', 9),
    ]);

    await controller.getBrandList(offset: 1);

    expect(repo.calls, ['1:local', '1:client']);
    expect(_names(controller.brandList), ['Beta', 'Alpha']);
    expect(_names(controller.brandListSorted), ['Alpha', 'Beta']);
    // reset + client sort + explicit
    expect(notifications, 3);
  });

  test('subsequent pages append brands and update offset and limit', () async {
    repo.clientResponse = _clientSuccess([
      _brandJson(2, 'Beta', 5),
      _brandJson(3, 'Alpha', 9),
    ]);
    await controller.getBrandList(offset: 1);
    notifications = 0;

    repo.clientResponse = _clientSuccess(
      [_brandJson(4, 'Delta', 7)],
      offset: 2,
      limit: 24,
    );
    await controller.getBrandList(offset: 2);

    expect(repo.calls, ['1:local', '1:client', '2:client']);
    expect(controller.brandModel!.offset, 2);
    expect(controller.brandModel!.limit, 24);
    expect(_names(controller.brandModel!.brands),
        ['Beta', 'Alpha', 'Delta']);
    expect(_names(controller.brandList), ['Beta', 'Alpha', 'Delta']);
    expect(_names(controller.brandListSorted), ['Beta', 'Alpha', 'Delta']);
    expect(notifications, 1);
  });

  test('subsequent page failure leaves collected brands untouched', () async {
    repo.clientResponse = _clientSuccess([_brandJson(2, 'Beta', 5)]);
    await controller.getBrandList(offset: 1);
    notifications = 0;

    repo.clientResponse = _clientSuccess(
      [_brandJson(4, 'Delta', 7)],
      statusCode: 500,
      offset: 2,
    );
    await controller.getBrandList(offset: 2);

    expect(_names(controller.brandList), ['Beta']);
    expect(_names(controller.brandModel!.brands), ['Beta']);
    expect(controller.brandModel!.offset, 1);
    expect(notifications, 0);
  });

  test('subsequent page with no loaded brand model updates to empty list',
      () async {
    repo.clientResponse = _clientSuccess([_brandJson(4, 'Delta', 7)], offset: 2);

    await controller.getBrandList(offset: 2);

    expect(repo.calls, ['2:client']);
    expect(controller.brandModel, isNull);
    expect(controller.brandList, isEmpty);
    expect(controller.brandListSorted, isEmpty);
    expect(notifications, 1);
  });

  test('sortBrandList sorts by name and count and updates active flag',
      () async {
    repo.clientResponse = _clientSuccess([
      _brandJson(2, 'beta', 5),
      _brandJson(3, 'Alpha', 9),
      _brandJson(4, 'gamma', 2),
    ]);
    await controller.getBrandList(offset: 1);
    notifications = 0;

    controller.sortBrandList(1);
    expect(_names(controller.brandListSorted), ['Alpha', 'beta', 'gamma']);
    expect(controller.isTopBrand, isFalse);
    expect(controller.isAZ, isTrue);
    expect(controller.isZA, isFalse);
    expect(notifications, 1);

    controller.sortBrandList(2);
    expect(_names(controller.brandListSorted), ['gamma', 'beta', 'Alpha']);
    expect(controller.isTopBrand, isFalse);
    expect(controller.isAZ, isFalse);
    expect(controller.isZA, isTrue);
    expect(notifications, 2);

    controller.sortBrandList(0);
    expect(_names(controller.brandListSorted), ['Alpha', 'beta', 'gamma']);
    expect(controller.isTopBrand, isTrue);
    expect(controller.isAZ, isFalse);
    expect(controller.isZA, isFalse);
    expect(notifications, 3);
  });

  test('sortBrandList ignores unknown sort value without changing flags',
      () async {
    repo.clientResponse = _clientSuccess([_brandJson(2, 'Beta', 5)]);
    await controller.getBrandList(offset: 1);
    controller.sortBrandList(2);
    notifications = 0;

    controller.sortBrandList(9);

    expect(_names(controller.brandListSorted), ['Beta']);
    expect(controller.isZA, isTrue);
    expect(notifications, 1);
  });

  test('sortBrandList does nothing when no brand model is loaded', () {
    controller.sortBrandList(1);
    expect(controller.brandListSorted, isNull);
    expect(controller.isTopBrand, isTrue);
    expect(notifications, 0);
  });

  test('checkedToggleBrand toggles selected index ids and notifies', () async {
    repo.clientResponse = _clientSuccess([
      _brandJson(2, 'Beta', 5),
      _brandJson(3, 'Alpha', 9),
    ]);
    await controller.getBrandList(offset: 1);
    notifications = 0;

    controller.checkedToggleBrand(1);
    expect(controller.brandList[1].checked, isTrue);
    expect(controller.selectedBrandIds, [1]);
    expect(notifications, 1);

    controller.checkedToggleBrand(0);
    expect(controller.selectedBrandIds, [1, 0]);
    expect(notifications, 2);

    controller.checkedToggleBrand(1);
    expect(controller.brandList[1].checked, isFalse);
    expect(controller.selectedBrandIds, [0]);
    expect(notifications, 3);
  });

  test('uncheckSellerBrandList clears checked flags on loaded brands', () async {
    repo.clientResponse = _clientSuccess([
      _brandJson(2, 'Beta', 5),
      _brandJson(3, 'Alpha', 9),
    ]);
    await controller.getBrandList(offset: 1);
    controller.checkedToggleBrand(0);
    controller.checkedToggleBrand(1);
    expect(controller.brandList.every((b) => b.checked == true), isTrue);
    notifications = 0;

    controller.uncheckSellerBrandList();

    expect(controller.brandList.every((b) => b.checked == false), isTrue);
    expect(notifications, 0);
  });
}
