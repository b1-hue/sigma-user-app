import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_sixvalley_ecommerce/data/datasource/remote/dio/dio_client.dart';
import 'package:flutter_sixvalley_ecommerce/data/datasource/remote/dio/logging_interceptor.dart';
import 'package:flutter_sixvalley_ecommerce/di_container.dart' as di;
import 'package:flutter_sixvalley_ecommerce/features/order/domain/models/order_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/order/widgets/customer_order_state.dart';
import 'package:flutter_sixvalley_ecommerce/features/order_details/controllers/order_details_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/subscription/screens/monthly_subscription_screen.dart';
import 'package:flutter_sixvalley_ecommerce/localization/app_localization.dart';
import 'package:flutter_sixvalley_ecommerce/theme/light_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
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

class _FakeOrderDetails extends Fake
    with ChangeNotifier
    implements OrderDetailsController {
  final refreshed = <String>[];
  @override
  Future<void> getOrderFromOrderId(String orderID) async {
    refreshed.add(orderID);
  }
}

class _Adapter implements HttpClientAdapter {
  final posts = <({String path, dynamic data})>[];
  final gets = <String>[];
  bool failPost = false;
  int getStatus = 200;

  @override
  Future<ResponseBody> fetch(RequestOptions options,
      Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    if (options.method == 'POST') {
      posts.add((
        path: options.path,
        data: options.data is String ? jsonDecode(options.data) : options.data
      ));
      if (failPost) {
        throw DioException(
            requestOptions: options,
            response: Response(
                requestOptions: options,
                statusCode: 500,
                data: {'message': 'boom'}));
      }
      return ResponseBody.fromString('{}', 200, headers: {
        Headers.contentTypeHeader: ['application/json']
      });
    }
    gets.add(options.path);
    final data = options.path == '/api/v1/customer/subscription'
        ? {
            'purchase_balance': 500,
            'subscription': {'active': true},
            'packages': const [],
          }
        : {};
    return ResponseBody.fromString(jsonEncode(data), getStatus, headers: {
      Headers.contentTypeHeader: ['application/json']
    });
  }

  @override
  void close({bool force = false}) {}
}

Orders _order({
  int? id = 55,
  String orderStatus = 'pending',
  String? fulfillment,
  List<String> reasons = const [],
  Map<String, dynamic>? eligibility,
  String? cancelStatus,
  int shipmentCount = 1,
}) {
  return Orders()
    ..id = id
    ..orderStatus = orderStatus
    ..customerFulfillmentStatus = fulfillment
    ..customerPendingReasons = [...reasons]
    ..purchaseEligibility = eligibility
    ..customerCancelRequestStatus = cancelStatus
    ..shipmentCount = shipmentCount
    ..orderAmount = 100;
}

void main() {
  late _FakeOrderDetails details;
  late _Adapter adapter;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    adapter = _Adapter();
    final dio = Dio()..httpClientAdapter = adapter;
    di.sl.registerSingleton<DioClient>(DioClient('https://example.test', dio,
        loggingInterceptor: LoggingInterceptor(),
        sharedPreferences: await SharedPreferences.getInstance()));
    details = _FakeOrderDetails();
  });

  tearDown(() async {
    details.dispose();
    await di.sl.reset();
  });

  Widget app(Orders order) {
    return ChangeNotifierProvider<OrderDetailsController>.value(
      value: details,
      child: MaterialApp(
        theme: light(),
        locale: const Locale('en'),
        supportedLocales: const [Locale('en')],
        localizationsDelegates: const [
          _LabelsDelegate(),
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: SingleChildScrollView(child: CustomerOrderState(order: order)),
          ),
        ),
      ),
    );
  }

  testWidgets('delivered orders show the delivered badge only', (tester) async {
    await tester.pumpWidget(app(_order(orderStatus: 'delivered')));
    await tester.pumpAndSettle();
    expect(find.text('Delivered'), findsOneWidget);
    expect(find.byIcon(Icons.check_circle), findsOneWidget);
    expect(find.text('إلغاء الطلب'), findsNothing);
    expect(find.text('تم تسجيل رد المبلغ.'), findsNothing);
  });

  testWidgets('package refund completed/pending messages win before shipments',
      (tester) async {
    await tester.pumpWidget(app(_order(
        eligibility: {
          'package_refund': {'status': 'completed'}
        },
        shipmentCount: 3)));
    await tester.pumpAndSettle();
    expect(find.text('تم تسجيل رد المبلغ.'), findsOneWidget);
    expect(find.textContaining('شحنات'), findsNothing);

    await tester.pumpWidget(app(_order(
        eligibility: {
          'package_refund': {'status': 'pending'}
        })));
    await tester.pumpAndSettle();
    expect(find.text('Administration is reviewing the refund.'), findsOneWidget);
  });

  testWidgets('multi-vendor notice and pending requirements message are shown',
      (tester) async {
    await tester.pumpWidget(app(_order(
        fulfillment: 'pending_requirements',
        reasons: ['account_activation', 'monthly_subscription'],
        shipmentCount: 2)));
    await tester.pumpAndSettle();
    expect(
        find.text('يُجهَّز طلبك من أكثر من تاجر ويصلك على 2 شحنات.'),
        findsOneWidget);
    expect(find.text('الطلب بانتظار اختيار باقة لاستكمال الطلب'),
        findsOneWidget);
    expect(find.byIcon(Icons.schedule_rounded), findsOneWidget);
  });

  testWidgets('payment under review and preparing states use their messages and icons',
      (tester) async {
    await tester.pumpWidget(app(_order(
        fulfillment: 'pending_requirements',
        eligibility: {'stage': 'payment_under_review', 'message': 'ignored'})));
    await tester.pumpAndSettle();
    expect(find.text('الدفع قيد المراجعة'), findsOneWidget);

    await tester.pumpWidget(app(_order(
        fulfillment: 'pending_requirements',
        reasons: ['order_payment_review'])));
    await tester.pumpAndSettle();
    expect(find.text('الدفع قيد المراجعة'), findsOneWidget);

    await tester.pumpWidget(app(_order(
        fulfillment: 'pending_requirements',
        eligibility: {'message': 'رسالة الخادم'})));
    await tester.pumpAndSettle();
    expect(find.text('رسالة الخادم'), findsOneWidget);

    await tester.pumpWidget(app(_order(fulfillment: 'preparing')));
    await tester.pumpAndSettle();
    expect(find.text('قيد التجهيز'), findsOneWidget);
    expect(find.byIcon(Icons.inventory_2_outlined), findsOneWidget);
  });

  testWidgets('order status without fulfillment and non-cancellable status hide the cancel section',
      (tester) async {
    await tester.pumpWidget(app(_order(fulfillment: null, orderStatus: 'pending')));
    await tester.pumpAndSettle();
    expect(find.text('قيد التجهيز'), findsNothing);
    expect(find.text('إلغاء الطلب'), findsOneWidget);

    await tester.pumpWidget(app(_order(orderStatus: 'canceled')));
    await tester.pumpAndSettle();
    expect(find.text('إلغاء الطلب'), findsNothing);

    await tester.pumpWidget(app(_order(id: null)));
    await tester.pumpAndSettle();
    expect(find.text('إلغاء الطلب'), findsNothing);
  });

  testWidgets('cancel request statuses show their fixed messages', (tester) async {
    await tester.pumpWidget(app(_order(
        cancelStatus: 'pending', fulfillment: 'pending_requirements', reasons: ['monthly_subscription'])));
    await tester.pumpAndSettle();
    expect(find.text('Administration is reviewing the cancellation request.'),
        findsOneWidget);
    expect(find.text('إلغاء الطلب'), findsNothing);

    await tester.pumpWidget(app(_order(
        cancelStatus: 'rejected', fulfillment: 'pending_requirements', reasons: ['monthly_subscription'])));
    await tester.pumpAndSettle();
    expect(
        find.text(
            'The cancellation request was rejected. The order will continue.'),
        findsOneWidget);
    expect(find.text('إلغاء الطلب'), findsNothing);
  });

  testWidgets('cancel confirm posts cancel-order, refreshes and shows the pending snackbar',
      (tester) async {
    await tester.pumpWidget(app(_order()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('إلغاء الطلب'));
    await tester.pumpAndSettle();
    expect(find.text('إلغاء الطلب'), findsWidgets);
    expect(
        find.text(
            'سيُرسل طلب إلغاء الطلب بالكامل إلى الإدارة للمراجعة.'),
        findsOneWidget);
    // Dismiss first.
    await tester.tap(find.text('تراجع'));
    await tester.pumpAndSettle();
    expect(adapter.posts, isEmpty);
    expect(details.refreshed, isEmpty);

    await tester.tap(find.text('إلغاء الطلب'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('تأكيد الإلغاء'));
    await tester.pumpAndSettle();
    expect(adapter.posts, hasLength(1));
    expect(adapter.posts.single.path, '/api/v1/order/cancel-order');
    expect(adapter.posts.single.data, {'order_id': 55});
    expect(details.refreshed, ['55']);
    expect(
        find.text(
            'Administration is reviewing the cancellation request.'),
        findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });

  testWidgets('package cancellation posts to the refund endpoint and shows its snackbar',
      (tester) async {
    await tester.pumpWidget(app(_order(
        eligibility: {'can_cancel_for_package': true})));
    await tester.pumpAndSettle();
    await tester.tap(find.text('إلغاء الطلب'));
    await tester.pumpAndSettle();
    expect(
        find.text(
            'سيُلغى الطلب بالكامل ويُطلب رد ثمن المشتريات والشحن المدفوع.'),
        findsOneWidget);
    await tester.tap(find.text('تأكيد الإلغاء'));
    await tester.pumpAndSettle();
    expect(adapter.posts.single.path,
        '/api/v1/customer/order/55/package-cancellation');
    expect(details.refreshed, ['55']);
    expect(find.text('تم طلب إلغاء الطلب ورد المبلغ.'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });

  testWidgets('failed cancellation keeps the order page and shows the fixed error',
      (tester) async {
    adapter.failPost = true;
    await tester.pumpWidget(app(_order()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('إلغاء الطلب'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('تأكيد الإلغاء'));
    await tester.pumpAndSettle();
    expect(find.text('تعذر إلغاء الطلب. حدّث الصفحة أو تواصل مع الدعم.'),
        findsOneWidget);
    expect(details.refreshed, isEmpty);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });

  testWidgets('rejected payment and choose package actions appear from eligibility',
      (tester) async {
    await tester.pumpWidget(app(_order(
        fulfillment: 'pending_requirements',
        reasons: ['order_payment_rejected'],
        eligibility: {'next_action': 'choose_package'})));
    await tester.pumpAndSettle();
    expect(find.text('إعادة تقديم إثبات الدفع'), findsOneWidget);
    expect(find.text('الباقات'), findsOneWidget);

    await tester.tap(find.text('الباقات'));
    await tester.pumpAndSettle();
    expect(find.byType(MonthlySubscriptionScreen), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });
}
