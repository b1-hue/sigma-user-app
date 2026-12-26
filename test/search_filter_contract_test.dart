import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_sixvalley_ecommerce/data/datasource/remote/dio/dio_client.dart';
import 'package:flutter_sixvalley_ecommerce/features/search_product/domain/repositories/search_product_repository.dart';

class _FilterClient implements DioClient {
  final bodies = <Map<String, dynamic>>[];

  @override
  dynamic noSuchMethod(Invocation invocation) {
    expect(invocation.memberName, #post);
    expect(invocation.positionalArguments.single, '/api/v1/products/filter');
    bodies.add(Map<String, dynamic>.from(invocation.namedArguments[#data]));
    return Future.value(Response<dynamic>(
      requestOptions: RequestOptions(path: '/api/v1/products/filter'),
      data: {'products': [], 'total_size': 0},
      statusCode: 200,
    ));
  }
}

void main() {
  for (final term in ['QASigma', 'جهاز قياس + ١٢', 'test & 100%', '']) {
    test('filter preserves the UTF-8 search term "$term" and empty results',
        () async {
      final client = _FilterClient();
      final repo =
          SearchProductRepository(dioClient: client, sharedPreferences: null);
      final result = await repo.getSearchProductList(
        term,
        null,
        null,
        null,
        null,
        null,
        null,
        null,
        1,
        null,
      );
      expect(result.response?.statusCode, 200);
      expect(result.response?.data['products'], isEmpty);
      expect(client.bodies.single, {
        'search': base64Encode(utf8.encode(term)),
        'category': '[]',
        'brand': '[]',
        'product_authors': '[]',
        'publishing_houses': '[]',
        'sort_by': null,
        'price_min': null,
        'price_max': null,
        'limit': '20',
        'offset': 1,
        'guest_id': '1',
        'product_type': 'all',
      });
    });
  }

  test('later pages retain all filters', () async {
    final client = _FilterClient();
    final repo =
        SearchProductRepository(dioClient: client, sharedPreferences: null);
    await repo.getSearchProductList(
      'item',
      '[1]',
      '[2]',
      '[3]',
      '[4]',
      'low-high',
      '0',
      '10.75',
      3,
      'physical',
    );
    expect(client.bodies.single, {
      'search': base64Encode(utf8.encode('item')),
      'category': '[1]',
      'brand': '[2]',
      'product_authors': '[3]',
      'publishing_houses': '[4]',
      'sort_by': 'low-high',
      'price_min': '0',
      'price_max': '10.75',
      'limit': '20',
      'offset': 3,
      'guest_id': '1',
      'product_type': 'physical',
    });
  });
}
