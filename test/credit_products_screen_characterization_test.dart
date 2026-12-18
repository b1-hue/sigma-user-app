import 'dart:async';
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
import 'package:flutter_sixvalley_ecommerce/features/cart/controllers/cart_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/credit_products/screens/credit_products_screen.dart';
import 'package:flutter_sixvalley_ecommerce/features/order_details/controllers/order_details_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/splash/controllers/splash_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/splash/domain/models/config_model.dart';
import 'package:flutter_sixvalley_ecommerce/localization/app_localization.dart';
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
  Future<Response> Function(String uri, Map<String, dynamic>? query)? onGet;
  Future<Response> Function(String uri, dynamic data)? onPost;
  final List<String> getPaths = [];
  final List<String> postPaths = [];
  final List<dynamic> postData = [];

  @override
  Future<Response> get(
    String uri, {
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    ProgressCallback? onReceiveProgress,
  }) async {
    getPaths.add(uri);
    return onGet!(uri, queryParameters);
  }

  @override
  Future<Response> post(
    String uri, {
    data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    ProgressCallback? onSendProgress,
    ProgressCallback? onReceiveProgress,
  }) async {
    postPaths.add(uri);
    postData.add(data);
    return onPost!(uri, data);
  }
}

class _FakeAuth extends Fake with ChangeNotifier implements AuthController {
  _FakeAuth({this.loggedIn = true});
  bool loggedIn;
  @override
  bool isLoggedIn() => loggedIn;
}

class _FakeSplash extends Fake with ChangeNotifier implements SplashController {
  @override
  ConfigModel? get configModel => ConfigModel(
        currencySymbolPosition: 'right',
        decimalPointSettings: 2,
      );
  @override
  CurrencyList? get myCurrency =>
      CurrencyList(symbol: 'ج.م', exchangeRate: 1.0, code: 'EGP');
}

class _FakeTheme extends Fake with ChangeNotifier implements ThemeController {
  @override
  bool get darkTheme => false;
}

class _FakeCart extends Fake with ChangeNotifier implements CartController {}

class _FakeOrderDetails extends Fake
    with ChangeNotifier
    implements OrderDetailsController {}

Response _ok(String path, dynamic data) => Response(
      requestOptions: RequestOptions(path: path),
      statusCode: 200,
      data: data,
    );

Widget _shell(Widget home, {required _FakeAuth auth, Locale locale = const Locale('ar')}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<AuthController>.value(value: auth),
      ChangeNotifierProvider<SplashController>.value(value: _FakeSplash()),
      ChangeNotifierProvider<ThemeController>.value(value: _FakeTheme()),
      ChangeNotifierProvider<OrderDetailsController>.value(
          value: _FakeOrderDetails()),
      ChangeNotifierProvider<CartController>.value(value: _FakeCart()),
    ],
    child: MaterialApp(
      navigatorKey: navigatorKey,
      locale: locale,
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        _TestLabelsDelegate(),
        ...GlobalMaterialLocalizations.delegates,
      ],
      home: home,
    ),
  );
}

Future<void> _clearSnackBars(WidgetTester tester) async {
  final messenger =
      tester.state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger));
  messenger.clearSnackBars();
  await tester.pump();
}

void main() {
  late _FakeDioClient dio;

  setUp(() {
    dio = _FakeDioClient();
    di.sl.registerSingleton<DioClient>(dio);
  });

  tearDown(() async {
    await di.sl.reset();
  });

  testWidgets('guest sees products, read-only actions and sign-in guidance',
      (tester) async {
    dio.onGet = (uri, _) async {
      if (uri == '/api/v1/credit-products') {
        return _ok(uri, {
          'data': [
            {
              'id': 12,
              'name': 'Dental Chair',
              'unit_price': 15000,
              'public_code': 'DC-12',
            }
          ],
        });
      }
      throw DioException(requestOptions: RequestOptions(path: uri));
    };
    dio.onPost = (uri, _) async => throw StateError('no post expected');

    await tester.pumpWidget(
        _shell(const CreditProductsScreen(), auth: _FakeAuth(loggedIn: false)));
    await tester.pumpAndSettle();

    expect(dio.getPaths, ['/api/v1/credit-products']);
    expect(find.text('Dental Chair'), findsOneWidget);
    expect(find.text('كود: \u2066DC-12\u2069'), findsOneWidget);
    expect(find.text('\u206615000.00 ج.م\u2069'), findsOneWidget);
    expect(find.text('المنتجات'), findsOneWidget);
    expect(find.text('طلباتي'), findsOneWidget);
    expect(find.text('تحقق من الحد الائتماني الآن'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'طلب ائتمان'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'طلب ائتمان'));
    await tester.pump();
    expect(find.text('سجّل الدخول أولًا لإرسال طلب الائتمان.'), findsOneWidget);
    expect(find.byType(AlertDialog), findsNothing);
    expect(dio.postPaths, isEmpty);
    await _clearSnackBars(tester);

    await tester.tap(find.text('تحقق من الحد الائتماني الآن'));
    await tester.pump();
    expect(find.text('سجّل الدخول أولًا لإرسال طلبك.'), findsOneWidget);
    expect(dio.postPaths, isEmpty);
    await _clearSnackBars(tester);

    await tester.tap(find.text('طلباتي'));
    await tester.pumpAndSettle();
    expect(find.text('سجّل الدخول لمتابعة طلباتك.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('logged-in customer sees products and request history statuses',
      (tester) async {
    dio.onGet = (uri, _) async {
      if (uri == '/api/v1/credit-products') {
        return _ok(uri, {
          'data': [
            {
              'id': 12,
              'name': 'Dental Chair',
              'unit_price': 15000,
              'public_code': 'DC-12',
            },
            {
              'id': 13,
              'name': 'No Code',
              'unit_price': 'bad',
            },
          ],
        });
      }
      if (uri == '/api/v1/credit-products/my-requests') {
        return _ok(uri, {
          'requests': [
            {
              'status': 'responded',
              'admin_response': 'Approved for 3 months',
              'product_name': 'Dental Chair',
              'reference': 'CR-1',
            },
            {
              'status': 'pending',
              'product_name': null,
              'reference': 'CR-2',
            },
          ],
        });
      }
      throw DioException(requestOptions: RequestOptions(path: uri));
    };

    await tester.pumpWidget(
        _shell(const CreditProductsScreen(), auth: _FakeAuth(loggedIn: true)));
    await tester.pumpAndSettle();

    expect(dio.getPaths,
        ['/api/v1/credit-products', '/api/v1/credit-products/my-requests']);
    expect(find.text('Dental Chair'), findsOneWidget);
    expect(find.text('No Code'), findsOneWidget);
    expect(find.text('كود: \u2066DC-12\u2069'), findsOneWidget);
    expect(find.text('\u20660.00 ج.م\u2069'), findsOneWidget);
    expect(find.text('كود', findRichText: true), findsNothing);

    await tester.tap(find.text('طلباتي'));
    await tester.pumpAndSettle();

    expect(find.text('Dental Chair'), findsOneWidget);
    expect(find.text('رقم الطلب: \u2066CR-1\u2069'), findsOneWidget);
    expect(find.text('رقم الطلب: \u2066CR-2\u2069'), findsOneWidget);
    expect(find.text('تم الرد'), findsOneWidget);
    expect(find.text('قيد المراجعة'), findsOneWidget);
    expect(find.text('رد الإدارة: Approved for 3 months'), findsOneWidget);
    expect(find.text('منتج'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('empty product and request lists render empty states',
      (tester) async {
    dio.onGet = (uri, _) async {
      if (uri == '/api/v1/credit-products') {
        return _ok(uri, {'data': <dynamic>[]});
      }
      if (uri == '/api/v1/credit-products/my-requests') {
        return _ok(uri, {'requests': <dynamic>[]});
      }
      throw DioException(requestOptions: RequestOptions(path: uri));
    };

    await tester.pumpWidget(
        _shell(const CreditProductsScreen(), auth: _FakeAuth(loggedIn: true)));
    await tester.pumpAndSettle();

    expect(find.text('لا توجد منتجات متاحة حاليًا.'), findsOneWidget);

    await tester.tap(find.text('طلباتي'));
    await tester.pumpAndSettle();
    expect(find.text('لا توجد طلبات ائتمان بعد.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('credit request dialog sends trimmed message once and reloads',
      (tester) async {
    var productsCalls = 0;
    dio.onGet = (uri, _) async {
      if (uri == '/api/v1/credit-products') {
        productsCalls++;
        return _ok(uri, {
          'data': [
            {'id': 12, 'name': 'Dental Chair', 'unit_price': 15000}
          ],
        });
      }
      if (uri == '/api/v1/credit-products/my-requests') {
        return _ok(uri, {'requests': <dynamic>[]});
      }
      throw DioException(requestOptions: RequestOptions(path: uri));
    };
    final pendingPost = Completer<Response>();
    dio.onPost = (uri, data) => pendingPost.future;

    await tester.pumpWidget(
        _shell(const CreditProductsScreen(), auth: _FakeAuth(loggedIn: true)));
    await tester.pumpAndSettle();
    expect(productsCalls, 1);

    await tester.tap(find.widgetWithText(FilledButton, 'طلب ائتمان'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text('طلب ائتمان: Dental Chair'), findsOneWidget);
    expect(find.text('رسالة للإدارة (اختياري)'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '  cancelled draft  ');
    await tester.tap(find.text('إلغاء'));
    await tester.pumpAndSettle();
    expect(dio.postPaths, isEmpty);
    expect(productsCalls, 1);

    await tester.tap(find.widgetWithText(FilledButton, 'طلب ائتمان'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '  need 2 units  ');
    await tester.tap(find.text('إرسال الطلب'));
    await tester.pumpAndSettle();

    expect(dio.postPaths, ['/api/v1/credit-products/12/request']);
    expect(dio.postData, [
      {'message': 'need 2 units'}
    ]);
    final requestButton =
        find.widgetWithText(FilledButton, 'طلب ائتمان');
    expect(tester.widget<FilledButton>(requestButton).onPressed, isNull);

    await tester.tap(requestButton, warnIfMissed: false);
    await tester.pump();
    expect(dio.postPaths, hasLength(1));

    pendingPost.complete(_ok('/api/v1/credit-products/12/request',
        {'message': 'تم الإرسال للإدارة'}));
    await tester.pumpAndSettle();

    expect(find.text('تم الإرسال للإدارة'), findsOneWidget);
    expect(productsCalls, 2);
    expect(tester.widget<FilledButton>(requestButton).onPressed, isNotNull);
    await _clearSnackBars(tester);
    expect(tester.takeException(), isNull);
  });

  testWidgets('credit request sends empty payload without message and surfaces errors',
      (tester) async {
    dio.onGet = (uri, _) async {
      if (uri == '/api/v1/credit-products') {
        return _ok(uri, {
          'data': [
            {'id': 12, 'name': 'Dental Chair', 'unit_price': 15000}
          ],
        });
      }
      if (uri == '/api/v1/credit-products/my-requests') {
        return _ok(uri, {'requests': <dynamic>[]});
      }
      throw DioException(requestOptions: RequestOptions(path: uri));
    };
    var failWithServerMessage = true;
    dio.onPost = (uri, data) async {
      if (failWithServerMessage) {
        throw DioException(
          requestOptions: RequestOptions(path: uri),
          response: Response(
            requestOptions: RequestOptions(path: uri),
            statusCode: 422,
            data: {'message': 'الطلب مرفوض'},
          ),
        );
      }
      throw DioException(requestOptions: RequestOptions(path: uri));
    };

    await tester.pumpWidget(
        _shell(const CreditProductsScreen(), auth: _FakeAuth(loggedIn: true)));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(FilledButton, 'طلب ائتمان'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('إرسال الطلب'));
    await tester.pumpAndSettle();
    expect(find.text('الطلب مرفوض'), findsOneWidget);
    expect(dio.postData, [<String, dynamic>{}]);
    expect(tester.widget<FilledButton>(
            find.widgetWithText(FilledButton, 'طلب ائتمان')).onPressed,
        isNotNull);
    await _clearSnackBars(tester);

    failWithServerMessage = false;
    await tester.tap(find.widgetWithText(FilledButton, 'طلب ائتمان'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('إرسال الطلب'));
    await tester.pumpAndSettle();
    expect(find.text('تعذر إرسال الطلب. حاول مرة أخرى.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('credit limit check blocks duplicates and shows server or default message',
      (tester) async {
    dio.onGet = (uri, _) async {
      if (uri == '/api/v1/credit-products') {
        return _ok(uri, {'data': <dynamic>[]});
      }
      if (uri == '/api/v1/credit-products/my-requests') {
        return _ok(uri, {'requests': <dynamic>[]});
      }
      throw DioException(requestOptions: RequestOptions(path: uri));
    };
    final pending = Completer<Response>();
    dio.onPost = (uri, data) => pending.future;

    await tester.pumpWidget(
        _shell(const CreditProductsScreen(), auth: _FakeAuth(loggedIn: true)));
    await tester.pumpAndSettle();

    await tester.tap(find.text('تحقق من الحد الائتماني الآن'));
    await tester.pump();
    expect(find.text('جارٍ إرسال طلبك…'), findsOneWidget);
    expect(
        tester
            .widget<FilledButton>(find.widgetWithText(FilledButton, 'جارٍ إرسال طلبك…'))
            .onPressed,
        isNull);
    await tester.tap(find.text('جارٍ إرسال طلبك…'), warnIfMissed: false);
    await tester.pump();
    expect(dio.postPaths, ['/api/v1/credit-limit-request']);
    expect(dio.postData, [null]);

    pending.complete(_ok('/api/v1/credit-limit-request', {'message': 'تم استلام طلبك'}));
    await tester.pumpAndSettle();
    expect(find.text('تم استلام طلبك'), findsOneWidget);
    expect(find.text('تحقق من الحد الائتماني الآن'), findsOneWidget);
    await _clearSnackBars(tester);

    dio.onPost = (uri, data) async => _ok(uri, <String, dynamic>{});
    await tester.tap(find.text('تحقق من الحد الائتماني الآن'));
    await tester.pumpAndSettle();
    expect(find.text('سيتم مراجعة الحد الائتماني والتواصل معكم قريبًا.'),
        findsOneWidget);
    await _clearSnackBars(tester);

    dio.onPost = (uri, data) async => throw DioException(
          requestOptions: RequestOptions(path: uri),
          response: Response(
            requestOptions: RequestOptions(path: uri),
            statusCode: 422,
            data: {'message': 'خطأ في الطلب'},
          ),
        );
    await tester.tap(find.text('تحقق من الحد الائتماني الآن'));
    await tester.pumpAndSettle();
    expect(find.text('خطأ في الطلب'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('load failure shows retry and retry reloads products',
      (tester) async {
    var calls = 0;
    dio.onGet = (uri, _) async {
      if (uri == '/api/v1/credit-products') {
        calls++;
        if (calls == 1) {
          throw DioException(requestOptions: RequestOptions(path: uri));
        }
        return _ok(uri, {
          'data': [
            {'id': 12, 'name': 'Dental Chair', 'unit_price': 15000}
          ],
        });
      }
      if (uri == '/api/v1/credit-products/my-requests') {
        return _ok(uri, {'requests': <dynamic>[]});
      }
      throw DioException(requestOptions: RequestOptions(path: uri));
    };

    await tester.pumpWidget(
        _shell(const CreditProductsScreen(), auth: _FakeAuth(loggedIn: true)));
    await tester.pumpAndSettle();

    expect(find.text('تعذر تحميل الصفحة.'), findsOneWidget);
    expect(find.text('إعادة المحاولة'), findsOneWidget);

    await tester.tap(find.text('إعادة المحاولة'));
    await tester.pumpAndSettle();

    expect(calls, 2);
    expect(find.text('Dental Chair'), findsOneWidget);
    expect(find.text('تعذر تحميل الصفحة.'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('requests failure shows retry that reloads request history',
      (tester) async {
    var requestsCalls = 0;
    dio.onGet = (uri, _) async {
      if (uri == '/api/v1/credit-products') {
        return _ok(uri, {
          'data': [
            {'id': 12, 'name': 'Dental Chair', 'unit_price': 15000}
          ],
        });
      }
      if (uri == '/api/v1/credit-products/my-requests') {
        requestsCalls++;
        if (requestsCalls == 1) {
          throw DioException(requestOptions: RequestOptions(path: uri));
        }
        return _ok(uri, {
          'requests': [
            {'status': 'pending', 'product_name': 'Dental Chair', 'reference': 'CR-9'}
          ],
        });
      }
      throw DioException(requestOptions: RequestOptions(path: uri));
    };

    await tester.pumpWidget(
        _shell(const CreditProductsScreen(), auth: _FakeAuth(loggedIn: true)));
    await tester.pumpAndSettle();

    await tester.tap(find.text('طلباتي'));
    await tester.pumpAndSettle();
    expect(find.text('تعذر تحميل طلباتك.'), findsOneWidget);

    await tester.tap(find.text('إعادة المحاولة'));
    await tester.pumpAndSettle();

    expect(requestsCalls, 2);
    expect(find.text('رقم الطلب: \u2066CR-9\u2069'), findsOneWidget);
    expect(find.text('تعذر تحميل طلباتك.'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
