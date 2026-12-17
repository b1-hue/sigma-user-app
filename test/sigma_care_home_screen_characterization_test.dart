import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:flutter_sixvalley_ecommerce/data/datasource/remote/dio/dio_client.dart';
import 'package:flutter_sixvalley_ecommerce/di_container.dart' as di;
import 'package:flutter_sixvalley_ecommerce/features/auth/controllers/auth_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/banner/controllers/banner_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/banner/domain/models/banner_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/cart/controllers/cart_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/cart/domain/models/cart_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/category/controllers/category_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/category/domain/models/category_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/category/widgets/category_shimmer_widget.dart';
import 'package:flutter_sixvalley_ecommerce/features/category/widgets/sigma_category_rows.dart';
import 'package:flutter_sixvalley_ecommerce/features/home/screens/sigma_care_home_screen.dart';
import 'package:flutter_sixvalley_ecommerce/features/profile/controllers/profile_contrroller.dart';
import 'package:flutter_sixvalley_ecommerce/features/profile/domain/models/profile_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/splash/controllers/splash_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/splash/domain/models/config_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/wishlist/controllers/wishlist_controller.dart';
import 'package:flutter_sixvalley_ecommerce/localization/app_localization.dart';
import 'package:flutter_sixvalley_ecommerce/localization/controllers/localization_controller.dart';
import 'package:flutter_sixvalley_ecommerce/theme/controllers/theme_controller.dart';

class _Labels extends AppLocalization {
  _Labels(super.locale)
      : _values = jsonDecode(
            File('assets/language/${locale.languageCode}.json').readAsStringSync())
            as Map<String, dynamic>;
  final Map<String, dynamic> _values;
  @override
  String? translate(String? key) => _values[key]?.toString() ?? key;
}

class _LabelsDelegate extends LocalizationsDelegate<AppLocalization> {
  const _LabelsDelegate();
  @override
  bool isSupported(Locale locale) => true;
  @override
  Future<AppLocalization> load(Locale locale) =>
      SynchronousFuture(_Labels(locale));
  @override
  bool shouldReload(covariant LocalizationsDelegate<AppLocalization> old) => false;
}

class _FakeDioClient extends Fake implements DioClient {
  Response Function(String uri) responder = (uri) => Response(
        requestOptions: RequestOptions(path: uri),
        statusCode: 200,
        data: <String, dynamic>{},
      );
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
    return responder(uri);
  }
}

class _FakeAuth extends Fake with ChangeNotifier implements AuthController {
  _FakeAuth({this.loggedIn = false});
  bool loggedIn;
  @override
  bool isLoggedIn() => loggedIn;
}

class _FakeCategory extends Fake with ChangeNotifier implements CategoryController {
  _FakeCategory({List<CategoryModel>? categories})
      : categoryList = categories ?? const [];
  @override
  List<CategoryModel> categoryList;
}

class _FakeBanner extends Fake with ChangeNotifier implements BannerController {
  @override
  List<BannerModel>? get mainBannerList => const [];
}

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

class _FakeWishList extends Fake with ChangeNotifier implements WishListController {
  @override
  List<int> get addedIntoWish => [];
}

class _FakeProfile extends Fake with ChangeNotifier implements ProfileController {
  @override
  ProfileModel? get userInfoModel => null;
}

class _FakeCart extends Fake with ChangeNotifier implements CartController {
  @override
  List<CartModel> get cartList => const [];
}

class _FakeSplash extends Fake with ChangeNotifier implements SplashController {
  @override
  ConfigModel? get configModel => ConfigModel(
        currencyModel: 'single_currency',
        currencySymbolPosition: 'right',
        decimalPointSettings: 2,
      );
  @override
  CurrencyList? get myCurrency =>
      CurrencyList(symbol: 'EGP', exchangeRate: 1.0, code: 'EGP');
  @override
  CurrencyList? get usdCurrency =>
      CurrencyList(symbol: 'USD', exchangeRate: 1.0, code: 'USD');
}

Map<String, dynamic> _productJson() {
  final root = jsonDecode(
          File('test/fixtures/customer_products_20261012.json').readAsStringSync())
      as Map<String, dynamic>;
  final product = Map<String, dynamic>.from(
      (root['products'] as List).first as Map<String, dynamic>);
  product['name'] = 'Characterization Product';
  product['thumbnail'] = '';
  product['thumbnail_full_url'] = {
    'key': '',
    'path': null,
    'status': 404,
  };
  product['images_full_url'] = <dynamic>[];
  product['discount'] = 0;
  product['clearance_sale'] = null;
  product['current_stock'] = 10;
  return product;
}

Widget _wrap(
  Widget child, {
  required DioClient dio,
  _FakeAuth? auth,
  _FakeCategory? category,
  Locale locale = const Locale('en'),
}) {
  return MultiProvider(
    providers: [
      Provider<DioClient>.value(value: dio),
      ChangeNotifierProvider<AuthController>.value(value: auth ?? _FakeAuth()),
      ChangeNotifierProvider<CategoryController>.value(
          value: category ?? _FakeCategory()),
      ChangeNotifierProvider<BannerController>.value(value: _FakeBanner()),
      ChangeNotifierProvider<LocalizationController>.value(
          value: _FakeLocalization()),
      ChangeNotifierProvider<ThemeController>.value(value: _FakeTheme()),
      ChangeNotifierProvider<WishListController>.value(value: _FakeWishList()),
      ChangeNotifierProvider<ProfileController>.value(value: _FakeProfile()),
      ChangeNotifierProvider<CartController>.value(value: _FakeCart()),
      ChangeNotifierProvider<SplashController>.value(value: _FakeSplash()),
    ],
    child: MaterialApp(
      locale: locale,
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: const [
        _LabelsDelegate(),
        ...GlobalMaterialLocalizations.delegates,
      ],
      home: Scaffold(body: child),
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _FakeDioClient dio;

  setUp(() {
    dio = _FakeDioClient();
    di.sl.registerSingleton<DioClient>(dio);
  });

  tearDown(() async {
    await di.sl.reset();
  });

  Future<void> prepareView(WidgetTester tester) async {
    tester.view.physicalSize = const Size(500, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  }

  Future<void> pumpScreen(WidgetTester tester, {Widget? home}) async {
    await tester.pumpWidget(home ?? _wrap(const SigmaCareHomeScreen(), dio: dio));
    await tester.pump();
    await tester.pump();
  }

  Future<void> unmount(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
  }

  testWidgets('loads layout sections and renders heading, product and guest band',
      (tester) async {
    await prepareView(tester);
    dio.responder = (uri) {
      if (uri == '/api/v1/banners/homepage-layout') {
        return Response(
          requestOptions: RequestOptions(path: uri),
          statusCode: 200,
          data: {
            'product_sections': [
              {
                'key': 'latest_products',
                'title': 'Fallback title',
                'products': [_productJson()],
              },
              {
                'key': 'featured_products',
                'title': 'Empty section',
                'products': <dynamic>[],
              },
            ],
          },
        );
      }
      if (uri == '/api/v1/customer/purchasing-limit') {
        return Response(
          requestOptions: RequestOptions(path: uri),
          statusCode: 200,
          data: {'limit': null},
        );
      }
      throw StateError('unexpected request $uri');
    };

    await pumpScreen(tester);

    expect(tester.takeException(), isNull);
    expect(find.text('Latest Products'), findsOneWidget);
    expect(find.text('Fallback title'), findsNothing);
    expect(find.text('Empty section'), findsNothing);
    expect(find.text('Explore the latest additions to SIGMA.'), findsOneWidget);
    expect(find.text('Characterization Product'), findsOneWidget);
    expect(find.text('View all'), findsNWidgets(2));
    expect(find.text('Categories'), findsOneWidget);
    expect(find.byType(CategoryShimmerWidget), findsOneWidget);
    expect(find.byType(SigmaCategoryRows), findsNothing);
    expect(find.text('Track order'), findsNWidgets(2));
    expect(find.text('Contact us'), findsOneWidget);
    expect(
        find.text('Track your order and contact us whenever you need help.'),
        findsOneWidget);
    expect(dio.requests, contains('/api/v1/banners/homepage-layout'));
    expect(dio.requests, contains('/api/v1/customer/purchasing-limit'));
    expect(
        dio.requests.where((u) => u.startsWith('/api/v1/products/latest')),
        isEmpty);
    await unmount(tester);
  });

  testWidgets('legacy layout without sections fetches latest products',
      (tester) async {
    await prepareView(tester);
    dio.responder = (uri) {
      if (uri == '/api/v1/banners/homepage-layout') {
        return Response(
          requestOptions: RequestOptions(path: uri),
          statusCode: 200,
          data: {'theme': 'theme_sigma_care'},
        );
      }
      if (uri ==
          '/api/v1/products/latest?guest_id=1&limit=20&offset=1') {
        return Response(
          requestOptions: RequestOptions(path: uri),
          statusCode: 200,
          data: {
            'total_size': 1,
            'limit': 1,
            'offset': 1,
            'products': [_productJson()],
          },
        );
      }
      if (uri == '/api/v1/customer/purchasing-limit') {
        return Response(
          requestOptions: RequestOptions(path: uri),
          statusCode: 200,
          data: {'limit': null},
        );
      }
      throw StateError('unexpected request $uri');
    };

    await pumpScreen(tester);

    expect(tester.takeException(), isNull);
    expect(dio.requests, contains('/api/v1/products/latest?guest_id=1&limit=20&offset=1'));
    expect(find.text('Latest Products'), findsOneWidget);
    expect(find.text('Characterization Product'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('failed load shows retry button and retry reloads sections',
      (tester) async {
    await prepareView(tester);
    var layoutCalls = 0;
    dio.responder = (uri) {
      if (uri == '/api/v1/banners/homepage-layout') {
        layoutCalls++;
        if (layoutCalls == 1) throw Exception('offline');
        return Response(
          requestOptions: RequestOptions(path: uri),
          statusCode: 200,
          data: {
            'product_sections': [
              {
                'key': 'latest_products',
                'products': [_productJson()],
              },
            ],
          },
        );
      }
      if (uri == '/api/v1/customer/purchasing-limit') {
        return Response(
          requestOptions: RequestOptions(path: uri),
          statusCode: 200,
          data: {'limit': null},
        );
      }
      throw StateError('unexpected request $uri');
    };

    await pumpScreen(tester);

    expect(find.text('Could not load products. Retry'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('Latest Products'), findsNothing);
    expect(layoutCalls, 1);

    await tester.tap(find.text('Could not load products. Retry'));
    await tester.pump();
    await tester.pump();
    await tester.pump();

    expect(layoutCalls, 2);
    expect(find.text('Could not load products. Retry'), findsNothing);
    expect(find.text('Latest Products'), findsOneWidget);
    expect(find.text('Characterization Product'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('unknown section key uses server title and no view all action',
      (tester) async {
    await prepareView(tester);
    dio.responder = (uri) {
      if (uri == '/api/v1/banners/homepage-layout') {
        return Response(
          requestOptions: RequestOptions(path: uri),
          statusCode: 200,
          data: {
            'product_sections': [
              {
                'key': 'custom_section',
                'title': 'Custom Row',
                'products': [_productJson()],
              },
            ],
          },
        );
      }
      if (uri == '/api/v1/customer/purchasing-limit') {
        return Response(
          requestOptions: RequestOptions(path: uri),
          statusCode: 200,
          data: {'limit': null},
        );
      }
      throw StateError('unexpected request $uri');
    };

    await pumpScreen(tester);

    expect(find.text('Custom Row'), findsOneWidget);
    expect(find.text('Latest Products'), findsNothing);
    expect(find.text('View all'), findsOneWidget);
    expect(find.text('Characterization Product'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('arabic direction renders arabic labels and band',
      (tester) async {
    await prepareView(tester);
    dio.responder = (uri) {
      if (uri == '/api/v1/banners/homepage-layout') {
        return Response(
          requestOptions: RequestOptions(path: uri),
          statusCode: 200,
          data: {
            'product_sections': [
              {
                'key': 'latest_products',
                'products': [_productJson()],
              },
            ],
          },
        );
      }
      if (uri == '/api/v1/customer/purchasing-limit') {
        return Response(
          requestOptions: RequestOptions(path: uri),
          statusCode: 200,
          data: {'limit': null},
        );
      }
      throw StateError('unexpected request $uri');
    };

    await tester.pumpWidget(_wrap(
      const SigmaCareHomeScreen(),
      dio: dio,
      locale: const Locale('ar'),
    ));
    await tester.pump();
    await tester.pump();

    expect(find.text('أحدث المنتجات'), findsOneWidget);
    expect(find.text('اكتشف أحدث الإضافات إلى متجر سيجما.'), findsOneWidget);
    expect(find.text('عرض الكل'), findsNWidgets(2));
    expect(find.text('التصنيفات'), findsOneWidget);
    expect(find.text('تتبع الطلب'), findsNWidgets(2));
    expect(find.text('تواصل معنا'), findsOneWidget);
    expect(find.text('تابع طلبك وتواصل معنا في أي خطوة.'), findsOneWidget);
    expect(find.text('Characterization Product'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('non-empty categories render category rows and signed-in band renders',
      (tester) async {
    await prepareView(tester);
    dio.responder = (uri) {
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
      throw StateError('unexpected request $uri');
    };

    final categories = [
      CategoryModel.fromJson({
        'id': 1,
        'name': 'Cat A',
        'slug': 'cat-a',
        'icon': '',
      }),
      CategoryModel.fromJson({
        'id': 2,
        'name': 'Cat B',
        'slug': 'cat-b',
        'icon': '',
      }),
    ];

    await tester.pumpWidget(_wrap(
      const SigmaCareHomeScreen(),
      dio: dio,
      auth: _FakeAuth(loggedIn: true),
      category: _FakeCategory(categories: categories),
    ));
    await tester.pump();
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.byType(SigmaCategoryRows), findsOneWidget);
    expect(find.byType(CategoryShimmerWidget), findsNothing);
    expect(find.text('Cat A'), findsOneWidget);
    expect(find.text('Cat B'), findsOneWidget);
    expect(find.text('Track order'), findsNWidgets(2));
    expect(find.text('Contact us'), findsOneWidget);
    await unmount(tester);
  });
}
