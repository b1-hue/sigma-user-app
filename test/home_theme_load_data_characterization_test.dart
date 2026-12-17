import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:flutter_sixvalley_ecommerce/data/model/api_response.dart';
import 'package:flutter_sixvalley_ecommerce/features/address/controllers/address_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/address/domain/models/address_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/auth/controllers/auth_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/banner/controllers/banner_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/brand/controllers/brand_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/cart/controllers/cart_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/category/controllers/category_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/deal/controllers/featured_deal_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/deal/controllers/flash_deal_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/home/screens/aster_theme_home_screen.dart';
import 'package:flutter_sixvalley_ecommerce/features/home/screens/fashion_theme_home_screen.dart';
import 'package:flutter_sixvalley_ecommerce/features/home/screens/home_screens.dart';
import 'package:flutter_sixvalley_ecommerce/features/notification/controllers/notification_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/notification/domain/models/notification_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/order/controllers/order_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/order/domain/models/order_model.dart' hide Product;
import 'package:flutter_sixvalley_ecommerce/features/product/controllers/product_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/product/domain/models/product_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/profile/controllers/profile_contrroller.dart';
import 'package:flutter_sixvalley_ecommerce/features/profile/domain/models/profile_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/splash/controllers/splash_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/splash/domain/models/config_model.dart';
import 'package:flutter_sixvalley_ecommerce/main.dart';

class _Log {
  final List<String> events = [];
  void add(String event) => events.add(event);
}

class _FakeSplash extends Fake with ChangeNotifier implements SplashController {
  _FakeSplash(this.log);
  final _Log log;
  @override
  Future<bool> initConfig(
    BuildContext context,
    Function(ConfigModel? configModel)? onLocalDataReceived,
    Function(ConfigModel? configModel)? onApiDataReceived,
  ) async {
    log.add('splash.initConfig');
    return true;
  }
}

class _FakeCategory extends Fake with ChangeNotifier implements CategoryController {
  _FakeCategory(this.log);
  final _Log log;
  @override
  Future<void> getCategoryList(bool reload) async {
    log.add('category.getList($reload)');
  }
}

class _FakeBanner extends Fake with ChangeNotifier implements BannerController {
  _FakeBanner(this.log);
  final _Log log;
  @override
  Future<void> getBannerList() async {
    log.add('banner.getBannerList()');
  }
}

class _FakeAddress extends Fake with ChangeNotifier implements AddressController {
  _FakeAddress(this.log);
  final _Log log;
  @override
  Future<List<AddressModel>?> getAddressList({
    bool fromRemove = false,
    bool isShipping = false,
    bool isBilling = false,
    bool all = false,
  }) async {
    log.add('address.getAddressList()');
    return null;
  }
}

class _FakeCart extends Fake with ChangeNotifier implements CartController {
  _FakeCart(this.log);
  final _Log log;
  @override
  Future<ApiResponseModel> getCartData(BuildContext context,
      {bool reload = true}) async {
    log.add('cart.getCartData($reload)');
    return ApiResponseModel.withSuccess(null);
  }
}

class _FakeProduct extends Fake with ChangeNotifier implements ProductController {
  _FakeProduct(this.log);
  final _Log log;

  @override
  Future<void> getHomeCategoryProductList(bool reload) async {
    log.add('product.homeCategory($reload)');
  }

  @override
  Future<void> getLatestProductList(int offset, {bool isUpdate = false}) async {
    log.add('product.latest($offset,$isUpdate)');
  }

  @override
  Future<void> getSelectedProductModel(int offset, {bool isUpdate = true}) async {
    log.add('product.selected($offset,$isUpdate)');
  }

  @override
  Future<void> getFeaturedProductModel(int offset, {bool isUpdate = false}) async {
    log.add('product.featured($offset,$isUpdate)');
  }

  @override
  Future<void> getRecommendedProduct() async {
    log.add('product.recommended()');
  }

  @override
  Future<void> getClearanceAllProductList(int offset,
      {bool isUpdate = true}) async {
    log.add('product.clearance($offset,$isUpdate)');
  }

  @override
  Future<void> getMostDemandedProduct() async {
    log.add('product.mostDemanded()');
  }

  @override
  Future<void> getMostSearchingProduct(int offset,
      {bool isUpdate = true}) async {
    log.add('product.mostSearching($offset,$isUpdate)');
  }

  @override
  Future<void> findWhatYouNeed() async {
    log.add('product.findWhatYouNeed()');
  }

  @override
  Future<void> getJustForYouProduct(int offset,
      {bool isUpdate = true, int? limit}) async {
    log.add('product.justForYou($offset,$isUpdate)');
  }
}

class _FakeBrand extends Fake with ChangeNotifier implements BrandController {
  _FakeBrand(this.log);
  final _Log log;
  @override
  Future<void> getBrandList({required int offset, bool isUpdate = true}) async {
    log.add('brand.getList($offset,$isUpdate)');
  }
}

class _FakeFeaturedDeal extends Fake
    with ChangeNotifier
    implements FeaturedDealController {
  _FakeFeaturedDeal(this.log);
  final _Log log;
  @override
  Future<void> getFeaturedDealList() async {
    log.add('featuredDeal.getList()');
  }
}

class _FakeFlashDeal extends Fake with ChangeNotifier implements FlashDealController {
  _FakeFlashDeal(this.log);
  final _Log log;
  @override
  List<Product> get flashDealList {
    log.add('flash.flashDealList');
    return const [];
  }
}

class _FakeNotification extends Fake
    with ChangeNotifier
    implements NotificationController {
  _FakeNotification(this.log, {this.notificationModel});
  final _Log log;
  @override
  NotificationItemModel? notificationModel;
  @override
  Future<void> getNotificationList(int offset) async {
    log.add('notification.getList($offset)');
  }
}

class _FakeProfile extends Fake with ChangeNotifier implements ProfileController {
  _FakeProfile(this.log, {this.userInfoModel});
  final _Log log;
  @override
  ProfileModel? userInfoModel;
  @override
  Future<String> getUserInfo(BuildContext context) async {
    log.add('profile.getUserInfo');
    return '-1';
  }
}

class _FakeOrder extends Fake with ChangeNotifier implements OrderController {
  _FakeOrder(this.log, {this.orderModel});
  final _Log log;
  @override
  OrderModel? orderModel;
  @override
  Future<void> getOrderList(int offset, String status,
      {String? type, bool refresh = false}) async {
    log.add('order.getList($offset,$status,${type ?? 'null'},$refresh)');
  }
}

class _FakeAuth extends Fake with ChangeNotifier implements AuthController {
  _FakeAuth(this.log, {this.loggedIn = false});
  final _Log log;
  bool loggedIn;
  @override
  bool isLoggedIn() {
    log.add('auth.isLoggedIn');
    return loggedIn;
  }
}

class _Fixtures {
  _Fixtures({
    required this.log,
    required this.splash,
    required this.category,
    required this.banner,
    required this.address,
    required this.cart,
    required this.product,
    required this.brand,
    required this.featuredDeal,
    required this.flash,
    required this.notification,
    required this.profile,
    required this.order,
    required this.auth,
  });

  final _Log log;
  final _FakeSplash splash;
  final _FakeCategory category;
  final _FakeBanner banner;
  final _FakeAddress address;
  final _FakeCart cart;
  final _FakeProduct product;
  final _FakeBrand brand;
  final _FakeFeaturedDeal featuredDeal;
  final _FakeFlashDeal flash;
  final _FakeNotification notification;
  final _FakeProfile profile;
  final _FakeOrder order;
  final _FakeAuth auth;

  Widget wrap(Widget child) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<SplashController>.value(value: splash),
        ChangeNotifierProvider<CategoryController>.value(value: category),
        ChangeNotifierProvider<BannerController>.value(value: banner),
        ChangeNotifierProvider<AddressController>.value(value: address),
        ChangeNotifierProvider<CartController>.value(value: cart),
        ChangeNotifierProvider<ProductController>.value(value: product),
        ChangeNotifierProvider<BrandController>.value(value: brand),
        ChangeNotifierProvider<FeaturedDealController>.value(value: featuredDeal),
        ChangeNotifierProvider<FlashDealController>.value(value: flash),
        ChangeNotifierProvider<NotificationController>.value(value: notification),
        ChangeNotifierProvider<ProfileController>.value(value: profile),
        ChangeNotifierProvider<OrderController>.value(value: order),
        ChangeNotifierProvider<AuthController>.value(value: auth),
      ],
      child: MaterialApp(
        navigatorKey: navigatorKey,
        home: child,
      ),
    );
  }
}

_Fixtures _fixtures({
  bool loggedIn = false,
  NotificationItemModel? notificationModel,
  ProfileModel? userInfoModel,
  OrderModel? orderModel,
}) {
  final log = _Log();
  return _Fixtures(
    log: log,
    splash: _FakeSplash(log),
    category: _FakeCategory(log),
    banner: _FakeBanner(log),
    address: _FakeAddress(log),
    cart: _FakeCart(log),
    product: _FakeProduct(log),
    brand: _FakeBrand(log),
    featuredDeal: _FakeFeaturedDeal(log),
    flash: _FakeFlashDeal(log),
    notification:
        _FakeNotification(log, notificationModel: notificationModel),
    profile: _FakeProfile(log, userInfoModel: userInfoModel),
    order: _FakeOrder(log, orderModel: orderModel),
    auth: _FakeAuth(log, loggedIn: loggedIn),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> pumpProviders(WidgetTester tester, _Fixtures fixtures) async {
    await tester.pumpWidget(fixtures.wrap(const Scaffold(body: SizedBox())));
    expect(navigatorKey.currentContext, isNotNull);
  }

  Future<void> unmount(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
  }

  group('HomePage.loadData', () {
    testWidgets('guest order is preserved', (tester) async {
      final fixtures = _fixtures();
      await pumpProviders(tester, fixtures);

      await HomePage.loadData(false);

      expect(fixtures.log.events, [
        'flash.flashDealList',
        'splash.initConfig',
        'category.getList(false)',
        'banner.getBannerList()',
        'address.getAddressList()',
        'cart.getCartData(true)',
        'product.homeCategory(false)',
        'brand.getList(1,false)',
        'featuredDeal.getList()',
        'product.latest(1,false)',
        'product.selected(1,false)',
        'product.featured(1,false)',
        'product.recommended()',
        'product.clearance(1,false)',
        'notification.getList(1)',
        'auth.isLoggedIn',
      ]);
      await unmount(tester);
    });

    testWidgets('reload and signed-in profile load', (tester) async {
      final fixtures = _fixtures(
        loggedIn: true,
        notificationModel: NotificationItemModel(notification: [NotificationItem(title: 'x')]),
      );
      await pumpProviders(tester, fixtures);

      await HomePage.loadData(true);

      expect(fixtures.log.events, [
        'flash.flashDealList',
        'splash.initConfig',
        'category.getList(true)',
        'banner.getBannerList()',
        'address.getAddressList()',
        'cart.getCartData(true)',
        'product.homeCategory(true)',
        'brand.getList(1,true)',
        'featuredDeal.getList()',
        'product.latest(1,true)',
        'product.selected(1,true)',
        'product.featured(1,true)',
        'product.recommended()',
        'product.clearance(1,true)',
        'notification.getList(1)',
        'auth.isLoggedIn',
        'profile.getUserInfo',
      ]);
      await unmount(tester);
    });

    testWidgets('existing notification and profile skip duplicate loads', (tester) async {
      final fixtures = _fixtures(
        loggedIn: true,
        notificationModel: NotificationItemModel(notification: [NotificationItem(title: 'x')]),
        userInfoModel: ProfileModel(),
      );
      await pumpProviders(tester, fixtures);

      await HomePage.loadData(false);

      expect(fixtures.log.events, isNot(contains('notification.getList(1)')));
      expect(fixtures.log.events, isNot(contains('profile.getUserInfo')));
      expect(fixtures.log.events.last, 'auth.isLoggedIn');
      await unmount(tester);
    });
  });

  group('AsterThemeHomeScreen.loadData', () {
    testWidgets('guest order and notification load are preserved', (tester) async {
      final fixtures = _fixtures();
      await pumpProviders(tester, fixtures);

      await AsterThemeHomeScreen.loadData(false);

      expect(fixtures.log.events, [
        'splash.initConfig',
        'cart.getCartData(true)',
        'banner.getBannerList()',
        'category.getList(false)',
        'product.homeCategory(false)',
        'brand.getList(1,false)',
        'product.latest(1,false)',
        'product.selected(1,false)',
        'product.featured(1,false)',
        'featuredDeal.getList()',
        'product.recommended()',
        'product.findWhatYouNeed()',
        'product.justForYou(1,false)',
        'product.clearance(1,false)',
        'notification.getList(1)',
        'auth.isLoggedIn',
      ]);
      await unmount(tester);
    });

    testWidgets('reload calls reorder and profile for signed-in customer', (tester) async {
      final fixtures = _fixtures(
        loggedIn: true,
        notificationModel: NotificationItemModel(notification: [NotificationItem(title: 'x')]),
      );
      await pumpProviders(tester, fixtures);

      await AsterThemeHomeScreen.loadData(true);

      expect(fixtures.log.events, [
        'splash.initConfig',
        'cart.getCartData(true)',
        'banner.getBannerList()',
        'category.getList(true)',
        'product.homeCategory(true)',
        'brand.getList(1,true)',
        'product.latest(1,false)',
        'product.selected(1,false)',
        'product.featured(1,true)',
        'featuredDeal.getList()',
        'product.recommended()',
        'product.findWhatYouNeed()',
        'product.justForYou(1,true)',
        'product.clearance(1,true)',
        'notification.getList(1)',
        'auth.isLoggedIn',
        'profile.getUserInfo',
        'order.getList(1,delivered,reorder,false)',
      ]);
      await unmount(tester);
    });

    testWidgets('existing notification, profile and order skip loads', (tester) async {
      final fixtures = _fixtures(
        loggedIn: true,
        notificationModel: NotificationItemModel(notification: [NotificationItem(title: 'x')]),
        userInfoModel: ProfileModel(),
        orderModel: OrderModel(orders: [Orders()]),
      );
      await pumpProviders(tester, fixtures);

      await AsterThemeHomeScreen.loadData(false);

      expect(fixtures.log.events, isNot(contains('notification.getList(1)')));
      expect(fixtures.log.events, isNot(contains('profile.getUserInfo')));
      expect(fixtures.log.events.where((e) => e.startsWith('order.')), isEmpty);
      expect(fixtures.log.events.last, 'auth.isLoggedIn');
      await unmount(tester);
    });
  });

  group('FashionThemeHomePage.loadData', () {
    testWidgets('guest order is preserved', (tester) async {
      final fixtures = _fixtures();
      await pumpProviders(tester, fixtures);

      await FashionThemeHomePage.loadData(false);

      expect(fixtures.log.events, [
        'splash.initConfig',
        'flash.flashDealList',
        'banner.getBannerList()',
        'cart.getCartData(true)',
        'category.getList(false)',
        'product.homeCategory(false)',
        'brand.getList(1,false)',
        'product.latest(1,false)',
        'product.selected(1,false)',
        'product.featured(1,false)',
        'featuredDeal.getList()',
        'product.recommended()',
        'product.mostDemanded()',
        'product.mostSearching(1,false)',
        'product.clearance(1,false)',
        'notification.getList(1)',
        'auth.isLoggedIn',
      ]);
      await unmount(tester);
    });

    testWidgets('reload and signed-in profile load', (tester) async {
      final fixtures = _fixtures(
        loggedIn: true,
        notificationModel: NotificationItemModel(notification: [NotificationItem(title: 'x')]),
      );
      await pumpProviders(tester, fixtures);

      await FashionThemeHomePage.loadData(true);

      expect(fixtures.log.events, [
        'splash.initConfig',
        'flash.flashDealList',
        'banner.getBannerList()',
        'cart.getCartData(true)',
        'category.getList(true)',
        'product.homeCategory(true)',
        'brand.getList(1,true)',
        'product.latest(1,true)',
        'product.selected(1,false)',
        'product.featured(1,true)',
        'featuredDeal.getList()',
        'product.recommended()',
        'product.mostDemanded()',
        'product.mostSearching(1,true)',
        'product.clearance(1,true)',
        'notification.getList(1)',
        'auth.isLoggedIn',
        'profile.getUserInfo',
      ]);
      await unmount(tester);
    });

    testWidgets('existing notification and profile skip loads', (tester) async {
      final fixtures = _fixtures(
        loggedIn: true,
        notificationModel: NotificationItemModel(notification: [NotificationItem(title: 'x')]),
        userInfoModel: ProfileModel(),
      );
      await pumpProviders(tester, fixtures);

      await FashionThemeHomePage.loadData(false);

      expect(fixtures.log.events, isNot(contains('notification.getList(1)')));
      expect(fixtures.log.events, isNot(contains('profile.getUserInfo')));
      expect(fixtures.log.events.last, 'auth.isLoggedIn');
      await unmount(tester);
    });
  });
}
