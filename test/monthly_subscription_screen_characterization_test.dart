import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_sixvalley_ecommerce/data/datasource/remote/dio/dio_client.dart';
import 'package:flutter_sixvalley_ecommerce/data/datasource/remote/dio/logging_interceptor.dart';
import 'package:flutter_sixvalley_ecommerce/di_container.dart' as di;
import 'package:flutter_sixvalley_ecommerce/features/subscription/screens/monthly_subscription_screen.dart';
import 'package:flutter_sixvalley_ecommerce/localization/app_localization.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

class _Adapter implements HttpClientAdapter {
  final posts = <Map<String, dynamic>>[];
  final gets = <String>[];
  Object? error;
  Map<String, dynamic> payload = {};

  @override
  Future<ResponseBody> fetch(RequestOptions options,
      Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    if (options.method == 'POST') {
      final body =
          options.data is String ? jsonDecode(options.data) : options.data;
      posts.add(Map<String, dynamic>.from(body as Map));
      return ResponseBody.fromString('{}', 200, headers: {
        Headers.contentTypeHeader: ['application/json']
      });
    }
    gets.add(options.path);
    if (error != null) throw error!;
    return ResponseBody.fromString(jsonEncode(payload), 200, headers: {
      Headers.contentTypeHeader: ['application/json']
    });
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  late _Adapter adapter;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    adapter = _Adapter();
    final dio = Dio()..httpClientAdapter = adapter;
    di.sl.registerSingleton<DioClient>(DioClient('https://example.test', dio,
        loggingInterceptor: LoggingInterceptor(),
        sharedPreferences: await SharedPreferences.getInstance()));
  });

  tearDown(() async => di.sl.reset());

  Future<void> mount(WidgetTester tester) async {
    await tester.pumpWidget(MaterialApp(
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        _LabelsDelegate(),
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: const Directionality(
        textDirection: TextDirection.rtl,
        child: MonthlySubscriptionScreen(),
      ),
    ));
    await tester.pumpAndSettle();
  }

  testWidgets('renders wallet balance, notices, legacy payment and payment history rows',
      (tester) async {
    adapter.payload = {
      'purchase_balance': 1234.5,
      'auto_renew_waiting': true,
      'subscription': {
        'active': false,
        'legacy_open_payment': {'status': 'draft'},
      },
      'packages': const [],
      'payments': {
        'data': [
          {
            'terms_name': 'Gold',
            'quoted_amount': '200.00',
            'currency_code': 'EGP',
            'status': 'approved',
            'id': 77,
            'review_note': 'ملاحظة',
          },
          {
            'terms_name': null,
            'quoted_amount': '99',
            'currency_code': 'EGP',
            'status': 'weird',
            'id': 78,
            'review_note': null,
          },
        ],
      },
    };
    await mount(tester);

    expect(find.text('رصيد المحفظة'), findsOneWidget);
    expect(find.textContaining('1,234.5'), findsOneWidget);
    expect(find.text('إيداع رصيد المحفظة'), findsOneWidget);
    expect(
        find.text(
            'توجد عملية سابقة محفوظة في السجل. لا تُخصم تلقائيًا؛ تابع حالتها مع الإدارة.'),
        findsOneWidget);
    expect(
        find.text(
            'التجديد التلقائي مفعّل. باقتك متوقفة، وبمجرد إيداع قيمتها في المحفظة تتجدد تلقائيًا.'),
        findsOneWidget);
    expect(find.text('سجل دفعات الاشتراك'), findsOneWidget);
    expect(find.text('Gold · 200.00 EGP'), findsOneWidget);
    expect(find.textContaining('تم اعتماد الدفع · \u2066#77\u2069\nملاحظة'),
        findsOneWidget);
    expect(find.text('باقة · 99 EGP'), findsOneWidget);
    expect(find.textContaining('weird · \u2066#78\u2069'), findsOneWidget);
    expect(adapter.gets, ['/api/v1/customer/subscription']);
  });

  testWidgets('confirm dialog titles, preview lines and short balance behaviour',
      (tester) async {
    adapter.payload = {
      'purchase_balance': 500,
      'subscription': {'active': false},
      'packages': const [],
      'payments': {'data': const []},
    };
    await mount(tester);
    final dynamic state = tester.state(find.byType(MonthlySubscriptionScreen));

    // First purchase.
    var result = state.confirmWalletPayment(
        {'name': 'Gold', 'purchase_limit': 5000}, 200.0, false) as Future<bool>;
    await tester.pumpAndSettle();
    expect(find.text('الاشتراك في الباقة'), findsOneWidget);
    expect(find.text('Gold'), findsOneWidget);
    expect(find.text('طريقة الدفع'), findsOneWidget);
    expect(find.text('رصيد المحفظة'), findsWidgets);
    expect(find.text('رصيدك الآن'), findsOneWidget);
    expect(find.text('رصيدك بعد الخصم'), findsOneWidget);
    expect(find.text('تبدأ مدة جديدة 30 يومًا من الآن.'), findsOneWidget);
    await tester.tap(find.text('إلغاء'));
    await tester.pumpAndSettle();
    expect(await result, isFalse);

    // Upgrade (active, higher or equal purchase limit).
    adapter.payload['subscription'] = {
      'active': true,
      'allowance': {'base_limit': 3000}
    };
    state.load();
    await tester.pumpAndSettle();
    result = state.confirmWalletPayment(
        {'name': 'Platinum', 'purchase_limit': 5000}, 200.0, false) as Future<bool>;
    await tester.pumpAndSettle();
    expect(find.text('ترقية الباقة'), findsOneWidget);
    expect(find.text('تبدأ مدة جديدة 30 يومًا من الآن.'), findsOneWidget);
    await tester.tap(find.text('تأكيد الدفع'));
    await tester.pumpAndSettle();
    expect(await result, isTrue);

    // Downgrade (active, lower limit than the current base limit).
    result = state.confirmWalletPayment(
        {'name': 'Silver', 'purchase_limit': 1000}, 100.0, false) as Future<bool>;
    await tester.pumpAndSettle();
    expect(find.text('الانتقال لباقة أقل'), findsOneWidget);
    expect(
        find.text(
            'تحل محل باقتك الحالية بحد ائتماني أقل، وتبدأ مدة جديدة 30 يومًا من الآن.'),
        findsOneWidget);
    await tester.tap(find.text('تأكيد الدفع'));
    await tester.pumpAndSettle();
    expect(await result, isTrue);

    // Renewal.
    result = state.confirmWalletPayment(
        {'name': 'Platinum', 'purchase_limit': 5000}, 50.0, true) as Future<bool>;
    await tester.pumpAndSettle();
    expect(find.text('تجديد حد الباقة'), findsOneWidget);
    expect(find.text('يعود حد باقتك كاملًا ويبقى تاريخ الانتهاء كما هو.'),
        findsOneWidget);
    await tester.tap(find.text('تأكيد الدفع'));
    await tester.pumpAndSettle();
    expect(await result, isTrue);

    // Insufficient balance.
    adapter.payload['purchase_balance'] = 50;
    state.load();
    await tester.pumpAndSettle();
    result = state.confirmWalletPayment(
        {'name': 'Platinum', 'purchase_limit': 5000}, 200.0, false) as Future<bool>;
    await tester.pumpAndSettle();
    expect(find.text('رصيدك بعد الخصم'), findsNothing);
    expect(find.text('رصيد المحفظة غير كافٍ. اشحن المحفظة ثم أعد المحاولة.'),
        findsOneWidget);
    expect(find.text('شحن المحفظة'), findsOneWidget);
    await tester.tap(find.text('إلغاء'));
    await tester.pumpAndSettle();
    expect(await result, isFalse);

    // Missing balance hides the balance lines and is not treated as short.
    adapter.payload.remove('purchase_balance');
    adapter.payload['subscription'] = {'active': false};
    state.load();
    await tester.pumpAndSettle();
    result = state.confirmWalletPayment(
        {'name': 'Gold', 'purchase_limit': 5000}, 200.0, false) as Future<bool>;
    await tester.pumpAndSettle();
    expect(find.text('رصيدك الآن'), findsNothing);
    expect(find.text('رصيدك بعد الخصم'), findsNothing);
    expect(find.text('الاشتراك في الباقة'), findsOneWidget);
    await tester.tap(find.text('تأكيد الدفع'));
    await tester.pumpAndSettle();
    expect(await result, isTrue);
    expect(adapter.posts, isEmpty);
  });

  testWidgets('load failures map 429, timeouts, validation, server messages and fallback',
      (tester) async {
    adapter.payload = {
      'purchase_balance': 10,
      'subscription': {'active': false},
      'packages': const [],
      'payments': {'data': const []},
    };
    await mount(tester);
    final dynamic state = tester.state(find.byType(MonthlySubscriptionScreen));
    final options = RequestOptions(path: '/api/v1/customer/subscription');

    Future<void> failWith(Object error) async {
      adapter.error = error;
      state.load();
      await tester.pumpAndSettle();
    }

    await failWith(DioException(
        requestOptions: options,
        response: Response(
            requestOptions: options,
            statusCode: 429,
            headers: Headers()..set('retry-after', '45'))));
    expect(find.text('محاولات كثيرة. انتظر 45 ثانية ثم أعد المحاولة.'),
        findsOneWidget);
    expect(find.text('إعادة تحميل البيانات'), findsOneWidget);

    await failWith(DioException(
        requestOptions: options,
        response: Response(requestOptions: options, statusCode: 429)));
    expect(find.text('محاولات كثيرة. انتظر 60 ثانية ثم أعد المحاولة.'),
        findsOneWidget);

    await failWith(DioException(
        requestOptions: options, type: DioExceptionType.receiveTimeout));
    expect(
        find.text(
            'انتهت مهلة الاتصال. تحقق من حالة الدفع قبل إعادة المحاولة؛ لن يتكرر الخصم لنفس العملية.'),
        findsOneWidget);

    await failWith(DioException(
        requestOptions: options,
        type: DioExceptionType.connectionTimeout));
    expect(find.textContaining('انتهت مهلة الاتصال'), findsOneWidget);

    await failWith(DioException(
        requestOptions: options,
        response: Response(
            requestOptions: options,
            statusCode: 422,
            data: {
              'errors': {
                'subscription': ['خطأ أول']
              }
            })));
    expect(find.text('خطأ أول'), findsOneWidget);

    await failWith(DioException(
        requestOptions: options,
        response: Response(
            requestOptions: options,
            statusCode: 422,
            data: {'message': 'رسالة الخادم'})));
    expect(find.text('رسالة الخادم'), findsOneWidget);

    await failWith(DioException(
        requestOptions: options,
        response: Response(
            requestOptions: options,
            statusCode: 500,
            data: {'message': 'secret'})));
    expect(find.text('تعذر إتمام العملية. تحقق من الاتصال وأعد المحاولة.'),
        findsOneWidget);
    expect(find.text('secret'), findsNothing);

    await failWith(Exception('boom'));
    expect(find.text('تعذر إتمام العملية. تحقق من الاتصال وأعد المحاولة.'),
        findsOneWidget);

    adapter.error = null;
    await tester.tap(find.text('إعادة تحميل البيانات'));
    await tester.pumpAndSettle();
    expect(find.text('رصيد المحفظة'), findsOneWidget);
    expect(find.text('إعادة تحميل البيانات'), findsNothing);
  });
}
