import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_sixvalley_ecommerce/common/basewidget/custom_image_widget.dart';
import 'package:flutter_sixvalley_ecommerce/data/datasource/remote/dio/dio_client.dart';
import 'package:flutter_sixvalley_ecommerce/di_container.dart' as di;
import 'package:flutter_sixvalley_ecommerce/features/medical_device/screens/medical_device_details_screen.dart';
import 'package:flutter_sixvalley_ecommerce/features/splash/controllers/splash_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/splash/domain/models/config_model.dart';
import 'package:flutter_sixvalley_ecommerce/localization/app_localization.dart';
import 'package:flutter_sixvalley_ecommerce/main.dart' show navigatorKey;
import 'package:flutter_sixvalley_ecommerce/theme/light_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

class _Labels extends AppLocalization {
  _Labels(super.locale)
      : values = jsonDecode(
            File('assets/language/${locale.languageCode}.json')
                .readAsStringSync()) as Map<String, dynamic>;
  final Map<String, dynamic> values;
  @override
  String? translate(String? key) => values[key]?.toString() ?? key;
}

class _LabelsDelegate extends LocalizationsDelegate<AppLocalization> {
  const _LabelsDelegate();
  @override
  bool isSupported(Locale locale) => true;
  @override
  Future<AppLocalization> load(Locale locale) =>
      SynchronousFuture(_Labels(locale));
  @override
  bool shouldReload(covariant LocalizationsDelegate<AppLocalization> old) =>
      false;
}

class _FakeDioClient extends Fake implements DioClient {
  Future<Response> Function(String uri, Map<String, dynamic>? query)? onGet;
  Future<Response> Function(String uri, dynamic data)? onPost;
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

class _FakeSplash extends Fake with ChangeNotifier implements SplashController {
  @override
  ConfigModel get configModel => ConfigModel(
        currencyModel: 'single_currency',
        currencySymbolPosition: 'right',
        decimalPointSettings: 2,
      );
  @override
  CurrencyList get myCurrency =>
      CurrencyList(symbol: 'EGP', exchangeRate: 1.0, code: 'EGP');
  @override
  CurrencyList get usdCurrency =>
      CurrencyList(symbol: 'USD', exchangeRate: 1.0, code: 'USD');
}

Response _ok(String path, dynamic data) => Response(
      requestOptions: RequestOptions(path: path),
      statusCode: 200,
      data: data,
    );

Map<String, dynamic> _devicePayload({
  String? description,
  List<String> specs = const [],
  List<String> images = const [],
  double? price = 50000,
  double reportPrice = 500,
  bool signedIn = true,
  double? balance = 1000,
  Map<String, dynamic>? request,
  String cartState = 'unavailable',
  String purchaseMessage = '',
}) =>
    {
      'device': {
        'id': 1,
        'name': 'Ultrasound Pro',
        'description': description,
        'specifications': specs,
        'images': images,
        'image_url': 'https://example.test/main.png',
        'price': price,
        'report_price': reportPrice,
        'condition': 'used',
        'origin': 'ألمانيا',
      },
      'signed_in': signedIn,
      'wallet_balance': balance,
      if (request != null) 'request': request,
      'cart_state': cartState,
      'purchase_message': purchaseMessage,
    };

void main() {
  late _FakeDioClient dio;
  late Map<String, dynamic> payload;
  late bool fail;
  final toasts = <String>[];

  setUp(() {
    dio = _FakeDioClient();
    di.sl.registerSingleton<DioClient>(dio);
    payload = _devicePayload();
    fail = false;
    toasts.clear();
    dio.onGet = (uri, _) async {
      if (fail) {
        throw DioException(
            requestOptions: RequestOptions(path: uri),
            response: Response(
                requestOptions: RequestOptions(path: uri), statusCode: 500));
      }
      return _ok(uri, payload);
    };
    dio.onPost = (uri, data) async => _ok(uri, {'message': 'تم'});
  });

  tearDown(() async {
    await di.sl.reset();
  });

  Widget app(Widget home) {
    return ChangeNotifierProvider<SplashController>.value(
      value: _FakeSplash(),
      child: MaterialApp(
        navigatorKey: navigatorKey,
        theme: light(),
        locale: const Locale('en'),
        supportedLocales: const [Locale('en'), Locale('ar')],
        localizationsDelegates: const [
          _LabelsDelegate(),
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        home: home,
      ),
    );
  }

  void prepare(WidgetTester tester) {
    tester.view.physicalSize = const Size(500, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  }

  Future<void> mockToasts(WidgetTester tester) async {
    const toastChannel = MethodChannel('PonnamKarthik/fluttertoast');
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      toastChannel,
      (call) async {
        if (call.method == 'showToast' && call.arguments is Map) {
          toasts.add('${(call.arguments as Map)['msg']}');
        }
        return true;
      },
    );
    addTearDown(() => tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(toastChannel, null));
  }

  testWidgets('load failure shows retry and retry loads the device again',
      (tester) async {
    prepare(tester);
    fail = true;
    await tester.pumpWidget(app(const MedicalDeviceDetailsScreen(deviceId: 1)));
    await tester.pumpAndSettle();
    expect(find.textContaining('تعذر تحميل الجهاز. حاول تاني.'), findsOneWidget);
    final retry = find.textContaining('إعادة المحاولة');
    expect(retry, findsOneWidget);

    fail = false;
    await tester.tap(retry);
    await tester.pumpAndSettle();
    expect(find.text('Ultrasound Pro'), findsWidgets);
    expect(find.text('اطلب الكشف والتقرير الفني'), findsOneWidget);
  });

  testWidgets('gallery switches images, description and specifications blocks render',
      (tester) async {
    prepare(tester);
    payload = _devicePayload(
      description: 'وصف الجهاز بالتفصيل',
      specs: ['ميزة أولى', 'ميزة ثانية'],
      images: ['https://example.test/a.png', 'https://example.test/b.png'],
      request: {
        'step': 2,
        'via_cart': false,
        'steps': ['تم الدفع', 'جاري الفحص', 'تم التقرير', 'جاهز للشراء'],
        'conversation_id': 9,
      },
    );
    await tester.pumpWidget(app(const MedicalDeviceDetailsScreen(deviceId: 1)));
    await tester.pumpAndSettle();

    expect(find.text('وصف الجهاز بالتفصيل'), findsOneWidget);
    expect(find.text('الوصف'), findsOneWidget);
    expect(find.text('المواصفات'), findsOneWidget);
    expect(find.text('ميزة أولى'), findsOneWidget);
    expect(find.text('ميزة ثانية'), findsOneWidget);
    expect(find.text('صناعة ألمانيا'), findsOneWidget);
    expect(find.text('طلب الفحص بتاعك'), findsOneWidget);
    expect(find.text('تم الدفع'), findsOneWidget);
    expect(find.text('جاهز للشراء'), findsOneWidget);
    expect(find.text('افتح الرسائل'), findsOneWidget);
    expect(find.text('اطلب الكشف والتقرير الفني'), findsNothing);

    Finder image(String url) => find.byWidgetPredicate(
        (w) => w is CustomImageWidget && w.image == url);
    // Main image + its thumbnail show the selected image.
    expect(image('https://example.test/a.png'), findsNWidgets(2));
    expect(image('https://example.test/b.png'), findsOneWidget);
    await tester.tap(image('https://example.test/b.png'));
    await tester.pumpAndSettle();
    expect(image('https://example.test/b.png'), findsNWidgets(2));
    expect(image('https://example.test/a.png'), findsOneWidget);
  });

  testWidgets('request states cover signed out, unavailable fee and cart states',
      (tester) async {
    prepare(tester);
    payload = _devicePayload(signedIn: false, reportPrice: 500);
    await tester.pumpWidget(app(const MedicalDeviceDetailsScreen(deviceId: 1)));
    await tester.pumpAndSettle();
    expect(find.text('اطلب الكشف والتقرير الفني'), findsOneWidget);
    expect(find.text('سجّل دخولك الأول عشان تطلب الكشف.'), findsOneWidget);
    expect(find.text('بيتخصم من رصيد المحفظة'), findsOneWidget);

    payload = _devicePayload(signedIn: true, reportPrice: 0);
    await tester.pumpWidget(app(const MedicalDeviceDetailsScreen(deviceId: 2)));
    await tester.pumpAndSettle();
    expect(find.text('الكشف والتقرير الفني مش متاحين للطلب حاليًا.'),
        findsOneWidget);
    expect(find.text('اطلب الكشف والتقرير الفني'), findsNothing);

    payload = _devicePayload(
      request: {
        'step': 3,
        'via_cart': false,
        'steps': ['تم الدفع', 'جاري الفحص', 'تم التقرير', 'جاهز للشراء'],
      },
    );
    await tester.pumpWidget(app(const MedicalDeviceDetailsScreen(deviceId: 3)));
    await tester.pumpAndSettle();
    expect(find.text('طلب شراء الجهاز'), findsOneWidget);
    expect(find.text('افتح الرسائل'), findsNothing);

    payload = _devicePayload(
      request: {
        'step': 4,
        'via_cart': true,
        'steps': ['a', 'b', 'c', 'd'],
      },
      cartState: 'in_cart',
    );
    await tester.pumpWidget(app(const MedicalDeviceDetailsScreen(deviceId: 4)));
    await tester.pumpAndSettle();
    expect(find.text('الجهاز في سلة المشتريات.'), findsOneWidget);
    expect(find.text('كمّل الدفع'), findsOneWidget);

    payload = _devicePayload(
      request: {
        'step': 4,
        'via_cart': true,
        'steps': ['a', 'b', 'c', 'd'],
      },
      cartState: 'ordered',
    );
    await tester.pumpWidget(app(const MedicalDeviceDetailsScreen(deviceId: 5)));
    await tester.pumpAndSettle();
    expect(find.text('طلبت الجهاز.'), findsOneWidget);
    expect(find.text('تابع طلبك'), findsOneWidget);

    payload = _devicePayload(
      request: {
        'step': 4,
        'via_cart': true,
        'steps': ['a', 'b', 'c', 'd'],
      },
      cartState: 'sold_out',
    );
    await tester.pumpWidget(app(const MedicalDeviceDetailsScreen(deviceId: 6)));
    await tester.pumpAndSettle();
    expect(
        find.text('الجهاز ده اتباع. تواصل مع فريق الدعم لو محتاج جهاز زيه.'),
        findsOneWidget);

    payload = _devicePayload(
      request: {
        'step': 4,
        'via_cart': false,
        'steps': ['a', 'b', 'c', 'd'],
      },
      purchaseMessage: 'رسالة متابعة الشراء',
    );
    await tester.pumpWidget(app(const MedicalDeviceDetailsScreen(deviceId: 7)));
    await tester.pumpAndSettle();
    expect(find.text('رسالة متابعة الشراء'), findsOneWidget);
  });

  testWidgets('confirm sheet shows wallet lines and posts the inspection fee',
      (tester) async {
    prepare(tester);
    await mockToasts(tester);
    payload = _devicePayload(balance: 500, reportPrice: 500);
    await tester.pumpWidget(app(const MedicalDeviceDetailsScreen(deviceId: 1)));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('اطلب الكشف والتقرير الفني'));
    await tester.tap(find.text('اطلب الكشف والتقرير الفني'));
    await tester.pumpAndSettle();
    expect(find.text('تأكيد طلب الكشف'), findsOneWidget);
    expect(find.text('سعر الكشف'), findsOneWidget);
    expect(find.text('رصيد المحفظة'), findsOneWidget);
    expect(find.text('رصيدك بعد الخصم'), findsOneWidget);
    expect(find.textContaining('هيتم خصم'), findsOneWidget);
    await tester.tap(find.text('إلغاء'));
    await tester.pumpAndSettle();
    expect(dio.postPaths, isEmpty);

    await tester.tap(find.text('اطلب الكشف والتقرير الفني'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('تأكيد وخصم من المحفظة'));
    await tester.pumpAndSettle();
    expect(dio.postPaths, ['/api/v1/medical-devices/1/report-payment']);
    expect(dio.postData, [
      {'report_price': 500.0}
    ]);
    expect(toasts, contains('تم'));
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
  });
}
