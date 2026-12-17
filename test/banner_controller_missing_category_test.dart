import 'package:flutter/material.dart';
import 'package:flutter_sixvalley_ecommerce/common/enums/data_source_enum.dart';
import 'package:flutter_sixvalley_ecommerce/data/model/api_response.dart';
import 'package:flutter_sixvalley_ecommerce/features/banner/controllers/banner_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/banner/domain/services/banner_service_interface.dart';
import 'package:flutter_sixvalley_ecommerce/features/brand/controllers/brand_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/brand/domain/models/brand_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/category/controllers/category_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/category/domain/models/category_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

class _FakeBannerService implements BannerServiceInterface {
  @override
  Future<ApiResponseModel<T>> getList<T>({required DataSourceEnum source}) async {
    return ApiResponseModel<T>.withError('offline');
  }
}

class _FakeCategoryController extends Fake
    with ChangeNotifier
    implements CategoryController {
  @override
  List<CategoryModel> get categoryList => [CategoryModel(id: 1, name: 'Phones')];
}

class _FakeBrandController extends Fake
    with ChangeNotifier
    implements BrandController {
  @override
  List<BrandModel> get brandList => [BrandModel(id: 1, name: 'Acme')];
}

void main() {
  testWidgets('unknown category and brand banner ids are ignored instead of throwing',
      (tester) async {
    late BuildContext context;
    await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider<CategoryController>.value(
            value: _FakeCategoryController()),
        ChangeNotifierProvider<BrandController>.value(
            value: _FakeBrandController()),
      ],
      child: MaterialApp(
        home: Builder(builder: (ctx) {
          context = ctx;
          return const SizedBox();
        }),
      ),
    ));
    final controller = BannerController(
      bannerServiceInterface: _FakeBannerService(),
    );
    addTearDown(controller.dispose);

    controller.clickBannerRedirect(context, 999, null, 'category');
    controller.clickBannerRedirect(context, 999, null, 'brand');

    expect(tester.takeException(), isNull);
  });
}
