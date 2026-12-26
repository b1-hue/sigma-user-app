import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';
import 'package:flutter_sixvalley_ecommerce/data/datasource/remote/dio/dio_client.dart';
import 'package:flutter_sixvalley_ecommerce/data/model/api_response.dart';
import 'package:flutter_sixvalley_ecommerce/di_container.dart' as di;
import 'package:flutter_sixvalley_ecommerce/features/address/controllers/address_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/address/domain/models/address_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/auth/controllers/auth_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/banner/controllers/banner_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/banner/domain/models/banner_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/brand/controllers/brand_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/cart/controllers/cart_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/cart/domain/models/cart_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/category/controllers/category_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/category/domain/models/category_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/dashboard/screens/dashboard_screen.dart';
import 'package:flutter_sixvalley_ecommerce/features/dashboard/widgets/dashboard_menu_widget.dart';
import 'package:flutter_sixvalley_ecommerce/features/deal/controllers/featured_deal_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/deal/controllers/flash_deal_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/home/screens/sigma_care_home_screen.dart';
import 'package:flutter_sixvalley_ecommerce/features/medical_device/screens/medical_devices_screen.dart';
import 'package:flutter_sixvalley_ecommerce/features/notification/controllers/notification_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/notification/domain/models/notification_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/order/controllers/order_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/product/controllers/product_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/product/domain/models/product_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/profile/controllers/profile_contrroller.dart';
import 'package:flutter_sixvalley_ecommerce/features/profile/domain/models/profile_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/restock/controllers/restock_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/search_product/controllers/search_product_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/splash/controllers/splash_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/splash/domain/models/config_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/wishlist/controllers/wishlist_controller.dart';
import 'package:flutter_sixvalley_ecommerce/localization/app_localization.dart';
import 'package:flutter_sixvalley_ecommerce/localization/controllers/localization_controller.dart';
import 'package:flutter_sixvalley_ecommerce/main.dart' show navigatorKey;
import 'package:flutter_sixvalley_ecommerce/theme/controllers/theme_controller.dart';

class _TestLabels extends AppLocalization {
  _TestLabels(super.locale)
      : _values = jsonDecode(
            File('assets/language/${locale.languageCode}.json').readAsStringSync())
            as Map<String, dynamic>;
  final Map<String, dynamic> _values;
  @override
  String? translate(String? key) => _values[key]?.toString() ?? key;
}

class _TestLabelsDelegate extends LocalizationsDelegate<AppLocalization> {
  const _TestLabelsDelegate();
  @override
  bool isSupported(Locale locale) => true;
  @override
  Future<AppLocalization> load(Locale locale) =>
      SynchronousFuture(_TestLabels(locale));
  @override
  bool shouldReload(covariant LocalizationsDelegate<AppLocalization> old) => false;
}

class _FakeDioClient extends Fake implements DioClient {
  final List<String> requests = [];

  @override
  Future<Response> get(
    String uri, {
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    ProgressCallback? onReceiveProgress,
  }) async {
    requests.add(uri);
    if (uri == '/api/v1/banners/homepage-layout') {
      return Response(
        requestOptions: RequestOptions(path: uri),
        statusCode: 200,
        data: {'product_sections': <dynamic>[]},
      );
    }
    if (uri == '/api/v1/customer/purchasing-limit') {
      return Response(
        requestOptions: RequestOptions(path: uri),
        statusCode: 200,
        data: {'limit': null},
      );
    }
    if (uri == '/api/v1/medical-devices') {
      return Response(
        requestOptions: RequestOptions(path: uri),
        statusCode: 200,
        data: {'data': <dynamic>[], 'current_page': 1, 'last_page': 1},
      );
    }
    throw StateError('unexpected request $uri');
  }
}

class _FakeAuth extends Fake with ChangeNotifier implements AuthController {
  _FakeAuth({this.loggedIn = false, this.suspended = false});
  bool loggedIn;
  bool suspended;
  @override
  bool isLoggedIn() => loggedIn;
  @override
  bool get accountSuspended => suspended;
}

class _FakeFlashDeal extends Fake
    with ChangeNotifier
    implements FlashDealController {
  final List<(bool, bool)> calls = [];
  @override
  List<Product> get flashDealList => const [];
  @override
  Future<void> getFlashDealList(bool reload, bool notify) async {
    calls.add((reload, notify));
  }
}

class _FakeFeaturedDeal extends Fake
    with ChangeNotifier
    implements FeaturedDealController {
  int calls = 0;
  @override
  Future<void> getFeaturedDealList() async {
    calls++;
  }
}

class _FakeSplash extends Fake with ChangeNotifier implements SplashController {
  _FakeSplash({String activeTheme = 'theme_sigma_care', String businessMode = 'multi'})
      : _config = ConfigModel(
          activeTheme: activeTheme,
          businessMode: businessMode,
          brandSetting: '0',
          currencyModel: 'single_currency',
          currencySymbolPosition: 'right',
          decimalPointSettings: 2,
        );
  final ConfigModel _config;
  final List<String> businessPageCalls = [];
  int initConfigCalls = 0;
  @override
  ConfigModel? get configModel => _config;
  @override
  CurrencyList? get myCurrency =>
      CurrencyList(symbol: 'EGP', exchangeRate: 1.0, code: 'EGP');
  @override
  CurrencyList? get usdCurrency =>
      CurrencyList(symbol: 'USD', exchangeRate: 1.0, code: 'USD');
  @override
  bool get firstTimeConnectionCheck => true;
  @override
  Future<void> getBusinessPagesList(String type) async {
    businessPageCalls.add(type);
  }

  @override
  Future<bool> initConfig(
    BuildContext context,
    Function(ConfigModel? configModel)? onLocalDataReceived,
    Function(ConfigModel? configModel)? onApiDataReceived,
  ) async {
    initConfigCalls++;
    return true;
  }

  @override
  void setFirstTimeConnectionCheck(bool isChecked) {}
}

class _FakeCategory extends Fake
    with ChangeNotifier
    implements CategoryController {
  final List<bool> calls = [];
  @override
  List<CategoryModel> get categoryList => const [];
  @override
  Future<void> getCategoryList(bool reload) async {
    calls.add(reload);
  }
}

class _FakeBanner extends Fake with ChangeNotifier implements BannerController {
  int calls = 0;
  @override
  List<BannerModel>? get mainBannerList => const [];
  @override
  Future<void> getBannerList() async {
    calls++;
  }
}

class _FakeAddress extends Fake with ChangeNotifier implements AddressController {
  int calls = 0;
  @override
  Future<List<AddressModel>?> getAddressList({
    bool fromRemove = false,
    bool isShipping = false,
    bool isBilling = false,
    bool all = false,
  }) async {
    calls++;
    return const [];
  }
}

class _FakeProduct extends Fake
    with ChangeNotifier
    implements ProductController {
  final List<String> calls = [];
  @override
  Future<void> getHomeCategoryProductList(bool reload) async {
    calls.add('homeCategory:$reload');
  }

  @override
  Future<void> getLatestProductList(int offset, {bool isUpdate = false}) async {
    calls.add('latest:$offset:$isUpdate');
  }

  @override
  Future<void> getSelectedProductModel(int offset, {bool isUpdate = true}) async {
    calls.add('selected:$offset:$isUpdate');
  }

  @override
  Future<void> getFeaturedProductModel(int offset, {bool isUpdate = false}) async {
    calls.add('featured:$offset:$isUpdate');
  }

  @override
  Future<void> getRecommendedProduct() async {
    calls.add('recommended');
  }

  @override
  Future<void> getClearanceAllProductList(int offset,
      {bool isUpdate = true}) async {
    calls.add('clearance:$offset:$isUpdate');
  }

  @override
  Future<void> findWhatYouNeed() async {
    calls.add('findWhatYouNeed');
  }

  @override
  Future<void> getJustForYouProduct(int offset,
      {bool isUpdate = true, int? limit}) async {
    calls.add('justForYou:$offset:$isUpdate');
  }

  @override
  Future<void> getMostDemandedProduct() async {
    calls.add('mostDemanded');
  }

  @override
  Future<void> getMostSearchingProduct(int offset,
      {bool isUpdate = true}) async {
    calls.add('mostSearching:$offset:$isUpdate');
  }
}

class _FakeBrand extends Fake with ChangeNotifier implements BrandController {
  final List<(int, bool)> calls = [];
  @override
  Future<void> getBrandList({required int offset, bool isUpdate = true}) async {
    calls.add((offset, isUpdate));
  }
}

class _FakeCart extends Fake with ChangeNotifier implements CartController {
  int mergeCalls = 0;
  int getCartCalls = 0;
  @override
  List<CartModel> get cartList => const [];
  @override
  Future<bool> mergeGuestCart() async {
    mergeCalls++;
    return true;
  }

  @override
  Future<ApiResponseModel> getCartData(BuildContext context,
      {bool reload = true}) async {
    getCartCalls++;
    return ApiResponseModel.withSuccess(Response(
      requestOptions: RequestOptions(path: '/cart'),
      statusCode: 200,
      data: const [],
    ));
  }
}

class _FakeWishList extends Fake
    with ChangeNotifier
    implements WishListController {
  final List<String> getCalls = [];
  @override
  List<int> get addedIntoWish => const [];
  @override
  Future<void> getWishList(String searchText, {bool clearSearch = false}) async {
    getCalls.add(searchText);
  }
}

class _FakeRestock extends Fake with ChangeNotifier implements RestockController {
  final List<(int, bool)> calls = [];
  @override
  Future<void> getRestockProductList(int offset, {bool getAll = false}) async {
    calls.add((offset, getAll));
  }
}

class _FakeProfile extends Fake with ChangeNotifier implements ProfileController {
  int getUserInfoCalls = 0;
  @override
  ProfileModel? get userInfoModel => null;
  @override
  Future<String> getUserInfo(BuildContext context) async {
    getUserInfoCalls++;
    return '';
  }
}

class _FakeSearch extends Fake
    with ChangeNotifier
    implements SearchProductController {
  final List<String?> authorCalls = [];
  final List<String?> publishingCalls = [];
  @override
  Future<void> getAuthorList(String? slug) async {
    authorCalls.add(slug);
  }

  @override
  Future<void> getPublishingHouseList(String? slug) async {
    publishingCalls.add(slug);
  }
}

class _FakeNotification extends Fake
    with ChangeNotifier
    implements NotificationController {
  final List<int> calls = [];
  @override
  NotificationItemModel? notificationModel;
  @override
  Future<void> getNotificationList(int offset) async {
    calls.add(offset);
  }
}

class _FakeOrder extends Fake with ChangeNotifier implements OrderController {}

class _FakeLocalization extends Fake
    with ChangeNotifier
    implements LocalizationController {
  @override
  bool get isLtr => true;
}

class _FakeTheme extends Fake with ChangeNotifier implements ThemeController {
  @override
  bool get darkTheme => false;
}

class _Harness {
  _Harness({
    required this.dio,
    bool loggedIn = false,
    bool suspended = false,
    String activeTheme = 'theme_sigma_care',
  })  : auth = _FakeAuth(loggedIn: loggedIn, suspended: suspended),
        splash = _FakeSplash(activeTheme: activeTheme),
        flash = _FakeFlashDeal(),
        featured = _FakeFeaturedDeal(),
        category = _FakeCategory(),
        banner = _FakeBanner(),
        address = _FakeAddress(),
        product = _FakeProduct(),
        brand = _FakeBrand(),
        cart = _FakeCart(),
        wishList = _FakeWishList(),
        restock = _FakeRestock(),
        profile = _FakeProfile(),
        search = _FakeSearch(),
        notification = _FakeNotification(),
        order = _FakeOrder(),
        localization = _FakeLocalization(),
        theme = _FakeTheme();

  final _FakeDioClient dio;
  final _FakeAuth auth;
  final _FakeSplash splash;
  final _FakeFlashDeal flash;
  final _FakeFeaturedDeal featured;
  final _FakeCategory category;
  final _FakeBanner banner;
  final _FakeAddress address;
  final _FakeProduct product;
  final _FakeBrand brand;
  final _FakeCart cart;
  final _FakeWishList wishList;
  final _FakeRestock restock;
  final _FakeProfile profile;
  final _FakeSearch search;
  final _FakeNotification notification;
  final _FakeOrder order;
  final _FakeLocalization localization;
  final _FakeTheme theme;

  Widget app(Widget home) {
    final providers = <SingleChildWidget>[
      Provider<DioClient>.value(value: dio),
      ChangeNotifierProvider<AuthController>.value(value: auth),
      ChangeNotifierProvider<SplashController>.value(value: splash),
      ChangeNotifierProvider<FlashDealController>.value(value: flash),
      ChangeNotifierProvider<FeaturedDealController>.value(value: featured),
      ChangeNotifierProvider<CategoryController>.value(value: category),
      ChangeNotifierProvider<BannerController>.value(value: banner),
      ChangeNotifierProvider<AddressController>.value(value: address),
      ChangeNotifierProvider<ProductController>.value(value: product),
      ChangeNotifierProvider<BrandController>.value(value: brand),
      ChangeNotifierProvider<CartController>.value(value: cart),
      ChangeNotifierProvider<WishListController>.value(value: wishList),
      ChangeNotifierProvider<RestockController>.value(value: restock),
      ChangeNotifierProvider<ProfileController>.value(value: profile),
      ChangeNotifierProvider<SearchProductController>.value(value: search),
      ChangeNotifierProvider<NotificationController>.value(value: notification),
      ChangeNotifierProvider<OrderController>.value(value: order),
      ChangeNotifierProvider<LocalizationController>.value(value: localization),
      ChangeNotifierProvider<ThemeController>.value(value: theme),
    ];
    return MultiProvider(
      providers: providers,
      child: MaterialApp(
        navigatorKey: navigatorKey,
        locale: const Locale('en'),
        supportedLocales: const [Locale('en'), Locale('ar')],
        localizationsDelegates: const [
          _TestLabelsDelegate(),
          ...GlobalMaterialLocalizations.delegates,
        ],
        home: home,
      ),
    );
  }
}

Future<void> _settleHome(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
  await tester.pump(const Duration(milliseconds: 50));
}

List<CustomMenuWidget> _menuItems(WidgetTester tester) =>
    tester.widgetList<CustomMenuWidget>(find.byType(CustomMenuWidget)).toList();

void main() {
  late _FakeDioClient dio;

  setUp(() {
    dio = _FakeDioClient();
    di.sl.registerSingleton<DioClient>(dio);
  });

  tearDown(() async {
    await di.sl.reset();
  });

  testWidgets('guest startup loads dashboard data and renders five tabs',
      (tester) async {
    final h = _Harness(dio: dio);
    await tester.pumpWidget(h.app(const DashBoardScreen(pageIndex: null)));
    await _settleHome(tester);

    expect(h.flash.calls, [(true, true)]);
    expect(h.splash.businessPageCalls, ['default', 'pages']);
    expect(h.search.authorCalls, [null]);
    expect(h.search.publishingCalls, [null]);
    expect(h.cart.mergeCalls, 0);
    expect(h.wishList.getCalls, isEmpty);
    expect(h.restock.calls, isEmpty);
    expect(h.profile.getUserInfoCalls, 0);

    expect(h.splash.initConfigCalls, 1);
    expect(h.category.calls, [false]);
    expect(h.banner.calls, 1);
    expect(h.address.calls, 1);
    expect(h.cart.getCartCalls, 1);
    expect(h.product.calls, [
      'homeCategory:false',
      'latest:1:false',
      'selected:1:false',
      'featured:1:false',
      'recommended',
      'clearance:1:false',
    ]);
    expect(h.brand.calls, [(1, false)]);
    expect(h.featured.calls, 1);
    expect(h.notification.calls, [1]);

    expect(find.byType(SigmaCareHomeScreen), findsOneWidget);
    final menu = _menuItems(tester);
    expect(menu.map((m) => m.name).toList(),
        ['home', 'CATEGORY', 'medical_devices', 'cart', 'profile']);
    expect(menu.map((m) => m.isSelected).toList(),
        [true, false, false, false, false]);
    expect(menu.map((m) => m.showCartCount).toList(),
        [false, false, false, true, false]);
    expect(find.text('Home'), findsOneWidget);
    expect(
        find.descendant(
            of: find.byType(CustomMenuWidget),
            matching: find.text('Categories')),
        findsOneWidget);
    expect(
        find.descendant(
            of: find.byType(CustomMenuWidget),
            matching: find.text('Medical devices')),
        findsOneWidget);
    expect(
        find.descendant(
            of: find.byType(CustomMenuWidget), matching: find.text('Cart')),
        findsOneWidget);
    expect(
        find.descendant(
            of: find.byType(CustomMenuWidget), matching: find.text('Profile')),
        findsOneWidget);
    expect(dio.requests, contains('/api/v1/banners/homepage-layout'));
    expect(dio.requests, contains('/api/v1/customer/purchasing-limit'));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('logged-in active customer syncs cart, wishlist, restock and profile',
      (tester) async {
    final h = _Harness(dio: dio, loggedIn: true);
    await tester.pumpWidget(h.app(const DashBoardScreen(pageIndex: null)));
    await _settleHome(tester);

    expect(h.cart.mergeCalls, 1);
    expect(h.wishList.getCalls, ['']);
    expect(h.restock.calls, [(1, true)]);
    expect(h.profile.getUserInfoCalls, 2);
    expect(find.byType(SigmaCareHomeScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('suspended customer skips cart sync but still loads profile',
      (tester) async {
    final h = _Harness(dio: dio, loggedIn: true, suspended: true);
    await tester.pumpWidget(h.app(const DashBoardScreen(pageIndex: null)));
    await _settleHome(tester);

    expect(h.cart.mergeCalls, 0);
    expect(h.wishList.getCalls, isEmpty);
    expect(h.restock.calls, isEmpty);
    expect(h.profile.getUserInfoCalls, 2);
    expect(find.byType(SigmaCareHomeScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('suspended customer on cart sees blocked screen and can browse home',
      (tester) async {
    final h = _Harness(dio: dio, loggedIn: true, suspended: true);
    await tester.pumpWidget(h.app(const DashBoardScreen(pageIndex: 3)));
    await _settleHome(tester);

    expect(find.text('حسابك موقوف مؤقتًا'), findsOneWidget);
    expect(find.text('تصفح المنتجات'), findsOneWidget);
    expect(find.byType(SigmaCareHomeScreen), findsNothing);
    expect(_menuItems(tester).map((m) => m.isSelected).toList(),
        [false, false, false, true, false]);

    await tester.tap(find.text('تصفح المنتجات'));
    await _settleHome(tester);

    expect(find.text('حسابك موقوف مؤقتًا'), findsNothing);
    expect(find.byType(SigmaCareHomeScreen), findsOneWidget);
    expect(_menuItems(tester).map((m) => m.isSelected).toList(),
        [true, false, false, false, false]);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('didUpdateWidget applies the new page index without restarting startup',
      (tester) async {
    final h = _Harness(dio: dio, loggedIn: true, suspended: true);
    await tester.pumpWidget(h.app(const DashBoardScreen(pageIndex: 0)));
    await _settleHome(tester);
    expect(find.byType(SigmaCareHomeScreen), findsOneWidget);
    expect(h.splash.initConfigCalls, 1);

    await tester.pumpWidget(h.app(const DashBoardScreen(pageIndex: 3)));
    await _settleHome(tester);

    expect(find.text('حسابك موقوف مؤقتًا'), findsOneWidget);
    expect(_menuItems(tester).map((m) => m.isSelected).toList(),
        [false, false, false, true, false]);
    expect(h.splash.initConfigCalls, 1);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('default, aster and fashion themes trigger their own home loaders',
      (tester) async {
    final cases = <String, List<String>>{
      'default': ['latest:1:false', 'recommended'],
      'theme_aster': ['findWhatYouNeed', 'justForYou:1:false'],
      'fashion_custom': ['mostDemanded', 'mostSearching:1:false'],
    };
    for (final entry in cases.entries) {
      final h = _Harness(dio: dio, activeTheme: entry.key);
      await tester.pumpWidget(h.app(const DashBoardScreen(pageIndex: 2)));
      await _settleHome(tester);

      expect(tester.takeException(), isNull, reason: entry.key);
      for (final call in entry.value) {
        expect(h.product.calls, contains(call), reason: entry.key);
      }
      expect(find.byType(MedicalDevicesScreen), findsOneWidget,
          reason: entry.key);
      expect(_menuItems(tester).map((m) => m.isSelected).toList(),
          [false, false, true, false, false],
          reason: entry.key);
      await tester.pumpWidget(const SizedBox());
    }
  });
}
