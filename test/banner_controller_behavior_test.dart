import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_sixvalley_ecommerce/common/enums/data_source_enum.dart';
import 'package:flutter_sixvalley_ecommerce/data/local/cache_response.dart';
import 'package:flutter_sixvalley_ecommerce/data/model/api_response.dart';
import 'package:flutter_sixvalley_ecommerce/features/banner/controllers/banner_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/banner/domain/services/banner_service_interface.dart';
import 'package:flutter_sixvalley_ecommerce/features/brand/controllers/brand_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/brand/domain/models/brand_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/category/controllers/category_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/category/domain/models/category_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/product/domain/models/product_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

class _FakeBannerService implements BannerServiceInterface {
  _FakeBannerService({required this.local, required this.client});
  ApiResponseModel local;
  ApiResponseModel client;
  final List<DataSourceEnum> sources = [];

  @override
  Future<ApiResponseModel<T>> getList<T>({required DataSourceEnum source}) async {
    sources.add(source);
    final response = source == DataSourceEnum.local ? local : client;
    return ApiResponseModel<T>(response.response, response.error, response.isSuccess);
  }
}

class _FakeCategoryController extends Fake
    with ChangeNotifier
    implements CategoryController {
  _FakeCategoryController(this.categoryList);
  @override
  final List<CategoryModel> categoryList;
}

class _FakeBrandController extends Fake
    with ChangeNotifier
    implements BrandController {
  _FakeBrandController(this.brandList);
  @override
  final List<BrandModel> brandList;
}

Map<String, dynamic> _banner(int id, String type) => {
      'id': id,
      'banner_type': type,
      'photo': 'banner_$id.png',
      'title': 'Banner $id',
    };

ApiResponseModel _clientSuccess(List<Map<String, dynamic>> data) {
  return ApiResponseModel<Response>.withSuccess(Response(
    requestOptions: RequestOptions(path: '/banners'),
    statusCode: 200,
    data: data,
  ));
}

ApiResponseModel _localSuccess(List<Map<String, dynamic>> data) {
  return ApiResponseModel<CacheResponseData>.withSuccess(CacheResponseData(
    id: 1,
    endPoint: '/banners',
    header: '{}',
    response: jsonEncode(data),
    isSuccess: true,
  ));
}

Future<void> _settle() async {
  for (var i = 0; i < 10; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  group('getBannerList', () {
    test('maps every banner type from the client and notifies listeners', () async {
      final data = [
        _banner(1, 'Main Banner'),
        _banner(2, 'Promo Banner Middle Top'),
        _banner(3, 'Promo Banner Right'),
        _banner(4, 'Promo Banner Middle Bottom'),
        _banner(5, 'Promo Banner Bottom'),
        _banner(6, 'Promo Banner Left'),
        _banner(7, 'Sidebar Banner'),
        _banner(8, 'Top Side Banner'),
        _banner(9, 'Footer Banner'),
        _banner(10, 'Main Section Banner'),
        _banner(11, 'Main Banner'),
        _banner(12, 'Footer Banner'),
        _banner(13, 'Unknown Banner'),
      ];
      final service = _FakeBannerService(
        local: ApiResponseModel.withError('cache miss'),
        client: _clientSuccess(data),
      );
      final controller = BannerController(bannerServiceInterface: service);
      addTearDown(controller.dispose);
      var notifications = 0;
      controller.addListener(() => notifications++);

      await controller.getBannerList();
      await _settle();

      expect(service.sources, [DataSourceEnum.local, DataSourceEnum.client]);
      expect(controller.mainBannerList!.map((b) => b.id).toList(), [1, 11]);
      expect(controller.footerBannerList!.map((b) => b.id).toList(), [9, 12]);
      expect(controller.promoBannerMiddleTop!.id, 2);
      expect(controller.promoBannerRight!.id, 3);
      expect(controller.promoBannerMiddleBottom!.id, 4);
      expect(controller.promoBannerBottom!.id, 5);
      expect(controller.promoBannerLeft!.id, 6);
      expect(controller.sideBarBanner!.id, 7);
      expect(controller.topSideBarBannerBottom!.id, 8);
      expect(controller.mainSectionBanner!.id, 10);
      expect(controller.currentIndex, 0);
      expect(notifications, 1);
    });

    test('client data replaces cached local data and local-only data is kept',
        () async {
      final service = _FakeBannerService(
        local: _localSuccess([_banner(20, 'Main Banner')]),
        client: _clientSuccess([_banner(21, 'Main Banner')]),
      );
      final controller = BannerController(bannerServiceInterface: service);
      addTearDown(controller.dispose);
      var notifications = 0;
      controller.addListener(() => notifications++);

      await controller.getBannerList();
      await _settle();
      expect(controller.mainBannerList!.single.id, 21);
      expect(notifications, 2);

      service.client = ApiResponseModel.withError('offline');
      await controller.getBannerList();
      await _settle();
      expect(controller.mainBannerList!.single.id, 20);
      expect(notifications, 3);
    });

    test('setCurrentIndex and footer index update state and notify', () {
      final controller = BannerController(
        bannerServiceInterface: _FakeBannerService(
          local: ApiResponseModel.withError('none'),
          client: _clientSuccess(const []),
        ),
      );
      addTearDown(controller.dispose);
      var notifications = 0;
      controller.addListener(() => notifications++);

      controller.setCurrentIndex(2);
      controller.onChangeFooterBannerIndex(3);

      expect(controller.currentIndex, 2);
      expect(controller.footerBannerIndex, 3);
      expect(notifications, 2);
    });
  });

  group('clickBannerRedirect', () {
    late _FakeCategoryController categories;
    late _FakeBrandController brands;

    Future<BuildContext> pumpContext(WidgetTester tester) async {
      late BuildContext context;
      categories = _FakeCategoryController([
        CategoryModel(id: 1, name: 'Phones'),
        CategoryModel(id: 2, name: null),
      ]);
      brands = _FakeBrandController([
        BrandModel(id: 1, name: 'Acme'),
        BrandModel(id: 2, name: null),
      ]);
      await tester.pumpWidget(MultiProvider(
        providers: [
          ChangeNotifierProvider<CategoryController>.value(value: categories),
          ChangeNotifierProvider<BrandController>.value(value: brands),
        ],
        child: MaterialApp(
          home: Builder(builder: (ctx) {
            context = ctx;
            return const SizedBox();
          }),
        ),
      ));
      return context;
    }

    testWidgets('category, brand and product branches do not throw for valid ids',
        (tester) async {
      final context = await pumpContext(tester);
      final controller = BannerController(
        bannerServiceInterface: _FakeBannerService(
          local: ApiResponseModel.withError('none'),
          client: _clientSuccess(const []),
        ),
      );
      addTearDown(controller.dispose);

      controller.clickBannerRedirect(context, 1, null, 'category');
      controller.clickBannerRedirect(context, 2, null, 'category');
      controller.clickBannerRedirect(context, 1, null, 'brand');
      controller.clickBannerRedirect(context, 2, null, 'brand');
      final active = Product(id: 5, slug: 'active', status: 1);
      controller.clickBannerRedirect(context, null, active, 'product');
      final inactive = Product(id: 6, slug: 'inactive', status: 0);
      controller.clickBannerRedirect(context, null, inactive, 'product');
      controller.clickBannerRedirect(context, null, null, 'product');
      controller.clickBannerRedirect(context, null, null, 'custom');
      controller.clickBannerRedirect(context, null, null, 'custom', url: '');
      controller.clickBannerRedirect(context, null, null, 'unknown');
      expect(tester.takeException(), isNull);
    });
  });
}
