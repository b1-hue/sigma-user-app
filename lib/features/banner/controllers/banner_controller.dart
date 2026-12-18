import 'package:flutter/material.dart';
import 'package:flutter_sixvalley_ecommerce/common/enums/data_source_enum.dart';
import 'package:flutter_sixvalley_ecommerce/features/banner/domain/models/banner_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/banner/domain/services/banner_service_interface.dart';
import 'package:flutter_sixvalley_ecommerce/features/product/domain/models/product_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/brand/controllers/brand_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/category/controllers/category_controller.dart';
import 'package:flutter_sixvalley_ecommerce/helper/data_sync_helper.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter_sixvalley_ecommerce/helper/route_healper.dart';

class BannerController extends ChangeNotifier {
  final BannerServiceInterface? bannerServiceInterface;
  BannerController({required this.bannerServiceInterface});

  List<BannerModel>? _mainBannerList;
  List<BannerModel>? _footerBannerList;
  BannerModel? mainSectionBanner;
  BannerModel? sideBarBanner;
  Product? _product;
  int? _currentIndex;
  int? _footerBannerIndex;
  List<BannerModel>? get mainBannerList => _mainBannerList;
  List<BannerModel>? get footerBannerList => _footerBannerList;

  Product? get product => _product;
  int? get currentIndex => _currentIndex;
  int? get footerBannerIndex => _footerBannerIndex;

  BannerModel? promoBannerMiddleTop;
  BannerModel? promoBannerRight;
  BannerModel? promoBannerMiddleBottom;
  BannerModel? promoBannerLeft;
  BannerModel? promoBannerBottom;
  BannerModel? sideBarBannerBottom;
  BannerModel? topSideBarBannerBottom;

  Future<void> getBannerList() async {
    await DataSyncHelper.fetchAndSyncData(
      fetchFromLocal: () =>
          bannerServiceInterface!.getList(source: DataSourceEnum.local),
      fetchFromClient: () =>
          bannerServiceInterface!.getList(source: DataSourceEnum.client),
      onResponse: (data, _) => _applyBannerList(data),
    );
  }

  void _applyBannerList(dynamic data) {
    _mainBannerList = [];
    _footerBannerList = [];

    data.forEach((bannerModel) {
      _applyBannerType(bannerModel['banner_type'], bannerModel);
    });

    _currentIndex = 0;

    notifyListeners();
  }

  void _applyBannerType(dynamic bannerType, dynamic bannerModel) {
    switch (bannerType) {
      case 'Main Banner':
        _mainBannerList!.add(BannerModel.fromJson(bannerModel));
        break;
      case 'Promo Banner Middle Top':
        promoBannerMiddleTop = BannerModel.fromJson(bannerModel);
        break;
      case 'Promo Banner Right':
        promoBannerRight = BannerModel.fromJson(bannerModel);
        break;
      case 'Promo Banner Middle Bottom':
        promoBannerMiddleBottom = BannerModel.fromJson(bannerModel);
        break;
      case 'Promo Banner Bottom':
        promoBannerBottom = BannerModel.fromJson(bannerModel);
        break;
      case 'Promo Banner Left':
        promoBannerLeft = BannerModel.fromJson(bannerModel);
        break;
      case 'Sidebar Banner':
        sideBarBanner = BannerModel.fromJson(bannerModel);
        break;
      case 'Top Side Banner':
        topSideBarBannerBottom = BannerModel.fromJson(bannerModel);
        break;
      case 'Footer Banner':
        _footerBannerList?.add(BannerModel.fromJson(bannerModel));
        break;
      case 'Main Section Banner':
        mainSectionBanner = BannerModel.fromJson(bannerModel);
        break;
    }
  }

  void setCurrentIndex(int index) {
    _currentIndex = index;
    notifyListeners();
  }

  void onChangeFooterBannerIndex(int index) {
    _footerBannerIndex = index;
    notifyListeners();
  }

  void clickBannerRedirect(
      BuildContext context, int? id, Product? product, String? type,
      {String? url}) {
    if (type == 'custom' && url != null && url.isNotEmpty) {
      launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } else if (type == 'category') {
      _redirectToCategoryBanner(context, id);
    } else if (type == 'product') {
      _redirectToProductBanner(product);
    } else if (type == 'brand') {
      _redirectToBrandBanner(context, id);
    }
  }

  void _redirectToCategoryBanner(BuildContext context, int? id) {
    final cIndex = Provider.of<CategoryController>(context, listen: false)
        .categoryList
        .indexWhere((element) => element.id == id);
    if (cIndex < 0) return;

    if (Provider.of<CategoryController>(context, listen: false)
            .categoryList[cIndex]
            .name !=
        null) {
      RouterHelper.getBrandCategoryRoute(
          action: RouteAction.push,
          isBrand: false,
          id: id ?? 1,
          name:
              '${Provider.of<CategoryController>(context, listen: false).categoryList[cIndex].name}');
    }
  }

  void _redirectToProductBanner(Product? product) {
    if (product != null && product.status == 1) {
      RouterHelper.getProductDetailsRoute(
          action: RouteAction.push,
          productId: product.id!,
          slug: product.slug!);
    }
  }

  void _redirectToBrandBanner(BuildContext context, int? id) {
    final bIndex = Provider.of<BrandController>(context, listen: false)
        .brandList
        .indexWhere((element) => element.id == id);
    if (bIndex < 0) return;

    if (Provider.of<BrandController>(context, listen: false)
            .brandList[bIndex]
            .name !=
        null) {
      RouterHelper.getBrandCategoryRoute(
          action: RouteAction.push,
          isBrand: true,
          id: id!,
          name:
              '${Provider.of<BrandController>(context, listen: false).brandList[bIndex].name}');
    }
  }
}
