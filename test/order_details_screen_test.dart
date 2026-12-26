import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_sixvalley_ecommerce/data/model/api_response.dart';
import 'package:flutter_sixvalley_ecommerce/features/auth/controllers/auth_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/checkout/controllers/checkout_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/order/controllers/order_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/order_details/controllers/order_details_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/order_details/domain/services/order_details_service_interface.dart';
import 'package:flutter_sixvalley_ecommerce/features/order_details/screens/order_details_screen.dart';
import 'package:flutter_sixvalley_ecommerce/features/profile/controllers/profile_contrroller.dart';
import 'package:flutter_sixvalley_ecommerce/features/review/controllers/review_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/splash/controllers/splash_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/splash/domain/models/config_model.dart';
import 'package:flutter_sixvalley_ecommerce/helper/price_converter.dart';
import 'package:flutter_sixvalley_ecommerce/localization/app_localization.dart';
import 'package:flutter_sixvalley_ecommerce/localization/controllers/localization_controller.dart';
import 'package:flutter_sixvalley_ecommerce/main.dart';
import 'package:flutter_sixvalley_ecommerce/theme/controllers/theme_controller.dart';
import 'package:flutter_sixvalley_ecommerce/common/basewidget/amount_widget.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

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

class _FakeService extends Fake implements OrderDetailsServiceInterface {
  final List<String> calls = [];
  Future<ApiResponseModel> Function(String orderId)? onGetOrderDetails;
  Future<ApiResponseModel> Function(String orderId)? onGetOrderFromOrderId;
  Future<ApiResponseModel> Function(String orderId, String phone)? onTrackOrder;
  @override
  Future<ApiResponseModel> getOrderDetails(String orderID) {
    calls.add('details:$orderID');
    return onGetOrderDetails!(orderID);
  }

  @override
  Future<ApiResponseModel> getOrderFromOrderId(String orderID) {
    calls.add('order:$orderID');
    return onGetOrderFromOrderId!(orderID);
  }

  @override
  Future<ApiResponseModel> trackOrder(String orderId, String phoneNumber) {
    calls.add('track:$orderId:$phoneNumber');
    return onTrackOrder!(orderId, phoneNumber);
  }
}

class _FakeAuth extends Fake with ChangeNotifier implements AuthController {
  _FakeAuth({this.loggedIn = true});
  bool loggedIn;
  @override
  bool isLoggedIn() => loggedIn;
}

class _FakeProfile extends Fake with ChangeNotifier implements ProfileController {
  @override
  String userID = '-1';
}

class _FakeCheckout extends Fake with ChangeNotifier implements CheckoutController {
  int offlineListCalls = 0;
  @override
  Future<ApiResponseModel> getOfflinePaymentList() async {
    offlineListCalls++;
    return ApiResponseModel.withSuccess(_response('/offline', 200, const {}));
  }
}

class _FakeSplash extends Fake with ChangeNotifier implements SplashController {
  _FakeSplash()
      : _config = ConfigModel(
          currencyModel: 'single_currency',
          currencySymbolPosition: 'right',
          decimalPointSettings: 2,
          orderVerification: 0,
          refundDayLimit: 1,
        );
  final ConfigModel _config;
  @override
  ConfigModel? get configModel => _config;
  @override
  CurrencyList? get myCurrency =>
      CurrencyList(symbol: 'EGP', exchangeRate: 1.0, code: 'EGP');
  @override
  CurrencyList? get usdCurrency =>
      CurrencyList(symbol: 'USD', exchangeRate: 1.0, code: 'USD');
}

class _FakeTheme extends Fake with ChangeNotifier implements ThemeController {
  @override
  bool get darkTheme => false;
}

class _FakeLocalization extends Fake
    with ChangeNotifier
    implements LocalizationController {
  @override
  bool get isLtr => true;
}

class _FakeOrderController extends Fake
    with ChangeNotifier
    implements OrderController {}

class _FakeReview extends Fake with ChangeNotifier implements ReviewController {
  @override
  int get rating => 0;
  @override
  bool get isLoading => false;
  @override
  String? get errorText => null;
  @override
  void removeData() {}
}

Response _response(String path, int statusCode, dynamic data) => Response(
      requestOptions: RequestOptions(path: path),
      statusCode: statusCode,
      data: data,
    );

ApiResponseModel _ok(dynamic data) => ApiResponseModel.withSuccess(_response('/test', 200, data));

ApiResponseModel _failure({int status = 500, dynamic data}) =>
    ApiResponseModel.withError(data ?? {'message': 'boom'},
        responseValue: _response('/test', status, data ?? {'message': 'boom'}));

String _price(double value) =>
    PriceConverter.withSymbol(value.toStringAsFixed(2), 'EGP', true);

Map<String, dynamic> _lineJson({
  int id = 11,
  int qty = 2,
  String price = '50',
  String discount = '5',
  String productType = 'physical',
  Map<String, dynamic>? order,
  Map<String, dynamic>? latestEditHistory,
}) =>
    {
      'id': id,
      'order_id': 100,
      'product_id': 1,
      'seller_id': 1,
      'qty': qty,
      'price': price,
      'tax': '0',
      'tax_model': 'exclude',
      'discount': discount,
      'delivery_status': 'processing',
      'payment_status': 'paid',
      'variant': '',
      'refund_request': 0,
      'product_details': {
        'id': 1,
        'name': 'QA Product',
        'slug': 'qa-product',
        'product_type': productType,
        'thumbnail': null,
        'thumbnail_full_url': {'key': null, 'path': null, 'status': 404},
      },
      'order': order ??
          {
            'is_shipping_free': 0,
            'order_status': 'processing',
            'refer_and_earn_discount': 0,
            'edited_status': 0,
          },
      if (latestEditHistory != null) 'latest_edit_history': latestEditHistory,
    };

Map<String, dynamic> _orderJson({
  int id = 100,
  String orderType = 'regular',
  String orderStatus = 'processing',
  String paymentStatus = 'paid',
  String paymentMethod = 'offline_payment',
  String? orderAmount = '135',
  String shippingCost = '15',
  String discountAmount = '0',
  String? totalTaxAmount = '10',
  String? taxModel = 'exclude',
  String? bringChangeAmount,
  String? createdAt = '2026-11-08T10:30:00.000Z',
  int isGuest = 0,
  Map<String, dynamic>? deliveryMan,
  String? deliverymanAssignedAt,
  String? orderNote,
}) =>
    {
      'id': id,
      'customer_id': 99,
      'order_status': orderStatus,
      'payment_status': paymentStatus,
      'payment_method': paymentMethod,
      'order_type': orderType,
      'order_amount': orderAmount,
      'shipping_cost': shippingCost,
      'discount_amount': discountAmount,
      'total_tax_amount': totalTaxAmount,
      'tax_model': taxModel,
      'bring_change_amount': bringChangeAmount,
      'created_at': createdAt,
      'is_guest': isGuest,
      'billing_address_data': '',
      'delivery_man': deliveryMan,
      'deliveryman_assigned_at': deliverymanAssignedAt,
      'order_note': orderNote,
      'order_details_count': 1,
    };

Widget _buildApp({
  required int orderId,
  required _FakeService service,
  required OrderDetailsController controller,
  required _FakeAuth auth,
  required _FakeCheckout checkout,
  _FakeProfile? profile,
  _FakeReview? review,
  String? phone,
  bool fromTrack = false,
}) {
  final app = MaterialApp(
    navigatorKey: navigatorKey,
    locale: const Locale('en'),
    supportedLocales: const [Locale('en'), Locale('ar')],
    localizationsDelegates: const [
      _TestLabelsDelegate(),
      ...GlobalMaterialLocalizations.delegates,
    ],
    home: OrderDetailsScreen(orderId: orderId, phone: phone, fromTrack: fromTrack),
  );
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<SplashController>.value(value: _FakeSplash()),
      ChangeNotifierProvider<ThemeController>.value(value: _FakeTheme()),
      ChangeNotifierProvider<OrderDetailsController>.value(value: controller),
      ChangeNotifierProvider<AuthController>.value(value: auth),
      ChangeNotifierProvider<CheckoutController>.value(value: checkout),
      ChangeNotifierProvider<ProfileController>.value(
          value: profile ?? _FakeProfile()),
      ChangeNotifierProvider<LocalizationController>.value(
          value: _FakeLocalization()),
      ChangeNotifierProvider<OrderController>.value(value: _FakeOrderController()),
      ChangeNotifierProvider<ReviewController>.value(
          value: review ?? _FakeReview()),
    ],
    child: app,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> prepareView(WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 3000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  }

  testWidgets('logged-in order loads details, payment info, totals and physical-only flag',
      (tester) async {
    await prepareView(tester);
    final service = _FakeService();
    service.onGetOrderDetails = (id) async => _ok([_lineJson()]);
    service.onGetOrderFromOrderId = (id) async => _ok(_orderJson());
    final controller = OrderDetailsController(orderDetailsServiceInterface: service);
    addTearDown(controller.dispose);
    final auth = _FakeAuth();
    final checkout = _FakeCheckout();

    await tester.pumpWidget(_buildApp(
        orderId: 100,
        service: service,
        controller: controller,
        auth: auth,
        checkout: checkout));
    await tester.pumpAndSettle();

    expect(service.calls, ['details:100', 'order:100']);
    expect(checkout.offlineListCalls, 1);
    expect(controller.onlyDigital, isTrue);

    expect(find.text('QA Product'), findsOneWidget);
    expect(find.text('Payment Info'), findsOneWidget);
    expect(find.text('Payment Status'), findsWidgets);
    expect(find.text('Payment Method'), findsOneWidget);
    expect(find.text('Paid'), findsNWidgets(2));
    expect(find.text('Transfer payment'), findsNWidgets(2));
    expect(find.text('Order Date'), findsOneWidget);
    expect(find.text('Order Type'), findsOneWidget);
    expect(find.text('Regular'), findsOneWidget);
    expect(find.text('Another Payment Info'), findsNothing);
    expect(find.text('See Payment Details'), findsNothing);
    expect(find.text('Amount to Be Returned'), findsNothing);
    expect(find.text('Change Request'), findsNothing);

    expect(find.text('Sub Total'), findsOneWidget);
    expect(find.text('Shipping Fee'), findsOneWidget);
    expect(find.text('Discount'), findsOneWidget);
    expect(find.text('Tax'), findsOneWidget);
    expect(
        find.byWidgetPredicate((widget) =>
            widget is AmountWidget && (widget.title ?? '').startsWith('Total')),
        findsOneWidget);
    expect(find.text(_price(100)), findsWidgets);
    expect(find.text(_price(15)), findsOneWidget);
    expect(find.text(_price(5)), findsOneWidget);
    expect(find.text(_price(10)), findsOneWidget);
    expect(find.text(_price(135)), findsWidgets);
  });

  testWidgets('digital line clears the only-digital flag during totals calculation',
      (tester) async {
    await prepareView(tester);
    final service = _FakeService();
    service.onGetOrderDetails = (id) async => _ok([_lineJson(productType: 'digital')]);
    service.onGetOrderFromOrderId = (id) async => _ok(_orderJson());
    final controller = OrderDetailsController(orderDetailsServiceInterface: service);
    addTearDown(controller.dispose);

    await tester.pumpWidget(_buildApp(
        orderId: 100,
        service: service,
        controller: controller,
        auth: _FakeAuth(),
        checkout: _FakeCheckout()));
    await tester.pumpAndSettle();

    expect(controller.onlyDigital, isFalse);
    expect(find.text('QA Product'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('edit history renders due/return rows, offline details and change request',
      (tester) async {
    await prepareView(tester);
    final line = _lineJson(
      order: {
        'is_shipping_free': 0,
        'order_status': 'processing',
        'refer_and_earn_discount': 0,
        'edited_status': 1,
        'offline_payments': {
          'id': 5,
          'payment_info': {'method_name': 'InstaPay', 'sender_name': 'Ahmed'},
          'created_at': '2026-11-08T10:30:00.000Z',
        },
      },
      latestEditHistory: {
        'id': 1,
        'order_due_amount': '30',
        'order_due_payment_status': 'paid',
        'order_due_payment_method': 'bank_transfer',
        'order_due_payment_info': {
          'sender_name': 'Ahmed',
          'method_name': 'InstaPay',
        },
        'order_return_amount': '20',
        'order_return_payment_status': 'pending',
        'order_return_payment_method': 'cash_on_delivery',
      },
    );
    final service = _FakeService();
    service.onGetOrderDetails = (id) async => _ok([line]);
    service.onGetOrderFromOrderId = (id) async => _ok(_orderJson(
        bringChangeAmount: '50.5',
        paymentStatus: 'paid',
        paymentMethod: 'offline_payment'));
    final controller = OrderDetailsController(orderDetailsServiceInterface: service);
    addTearDown(controller.dispose);

    await tester.pumpWidget(_buildApp(
        orderId: 100,
        service: service,
        controller: controller,
        auth: _FakeAuth(),
        checkout: _FakeCheckout()));
    await tester.pumpAndSettle();

    expect(find.text('Another Payment Info'), findsOneWidget);
    expect(find.text('Bank transfer'), findsOneWidget);
    expect(find.text('Cash on delivery'), findsOneWidget);
    expect(find.text('Amount to Be Returned'), findsOneWidget);
    expect(
        find.text('After editing your product list, you will receive this amount. Please wait for the admin to process the returned.'),
        findsOneWidget);
    expect(find.text('See Payment Details'), findsNWidgets(2));
    expect(find.text('Change Request'), findsOneWidget);
    final richText = tester.widget<RichText>(find.byWidgetPredicate((widget) =>
        widget is RichText && widget.text.toPlainText().contains('Please bring ')));
    expect(richText.text.toPlainText(), contains(_price(50.5)));
    expect(find.text(_price(20)), findsWidgets);
    expect(find.text(_price(90)), findsOneWidget);
    expect(find.text(_price(110)), findsOneWidget);
  });

  testWidgets('unpaid cash-on-delivery order hides the edit payment section',
      (tester) async {
    await prepareView(tester);
    final line = _lineJson(
      latestEditHistory: {
        'id': 1,
        'order_due_amount': '30',
        'order_due_payment_method': 'wallet',
      },
    );
    final service = _FakeService();
    service.onGetOrderDetails = (id) async => _ok([line]);
    service.onGetOrderFromOrderId = (id) async => _ok(_orderJson(
        paymentStatus: 'unpaid', paymentMethod: 'cash_on_delivery'));
    final controller = OrderDetailsController(orderDetailsServiceInterface: service);
    addTearDown(controller.dispose);

    await tester.pumpWidget(_buildApp(
        orderId: 100,
        service: service,
        controller: controller,
        auth: _FakeAuth(),
        checkout: _FakeCheckout()));
    await tester.pumpAndSettle();

    expect(find.text('Unpaid'), findsNWidgets(2));
    expect(find.text('Cash On Delivery'), findsNWidgets(2));
    expect(find.text('Another Payment Info'), findsNothing);
    expect(find.text('Wallet'), findsNothing);
    expect(find.text('Payment Status'), findsWidgets);
  });

  testWidgets('guest tracking uses trackOrder with the phone number', (tester) async {
    await prepareView(tester);
    final service = _FakeService();
    service.onTrackOrder = (id, phone) async => _ok([_lineJson()]);
    service.onGetOrderFromOrderId = (id) async => _ok(_orderJson(isGuest: 1));
    final controller = OrderDetailsController(orderDetailsServiceInterface: service);
    addTearDown(controller.dispose);

    await tester.pumpWidget(_buildApp(
        orderId: 100,
        service: service,
        controller: controller,
        auth: _FakeAuth(loggedIn: false),
        checkout: _FakeCheckout(),
        phone: '01012345678',
        fromTrack: true));
    await tester.pumpAndSettle();

    expect(service.calls, ['track:100:01012345678', 'order:100']);
    expect(find.text('Payment Info'), findsOneWidget);
    expect(find.text('QA Product'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('failed load shows retry and a successful retry restores the order', (tester) async {
    await prepareView(tester);
    final service = _FakeService();
    service.onGetOrderDetails = (id) async => _failure();
    service.onGetOrderFromOrderId = (id) async => _failure();
    final controller = OrderDetailsController(orderDetailsServiceInterface: service);
    addTearDown(controller.dispose);
    final checkout = _FakeCheckout();

    await tester.pumpWidget(_buildApp(
        orderId: 100,
        service: service,
        controller: controller,
        auth: _FakeAuth(),
        checkout: checkout));
    await tester.pumpAndSettle();

    expect(find.text('Could not load the order. Try again.'), findsOneWidget);
    expect(checkout.offlineListCalls, 0);

    service.onGetOrderDetails = (id) async => _ok([_lineJson()]);
    service.onGetOrderFromOrderId = (id) async => _ok(_orderJson());
    await tester.tap(find.text('Could not load the order. Try again.'));
    await tester.pumpAndSettle();

    expect(find.text('Payment Info'), findsOneWidget);
    expect(checkout.offlineListCalls, 1);
    expect(service.calls.where((call) => call == 'details:100').length, 2);
  });

  testWidgets('delivered order with delivery man opens the review dialog', (tester) async {
    await prepareView(tester);
    final service = _FakeService();
    service.onGetOrderDetails = (id) async => _ok([_lineJson()]);
    service.onGetOrderFromOrderId = (id) async => _ok(_orderJson(
        orderStatus: 'delivered',
        paymentStatus: 'paid',
        deliveryMan: {
          'id': 5,
          'f_name': 'Ali',
          'l_name': 'Hassan',
          'image_full_url': {'key': null, 'path': null, 'status': 404},
        },
        deliverymanAssignedAt: '2026-11-08T10:30:00.000Z'));
    final controller = OrderDetailsController(orderDetailsServiceInterface: service);
    addTearDown(controller.dispose);
    final review = _FakeReview();

    await tester.pumpWidget(_buildApp(
        orderId: 100,
        service: service,
        controller: controller,
        auth: _FakeAuth(),
        checkout: _FakeCheckout(),
        review: review));
    await tester.pumpAndSettle();

    expect(find.text('Ali Hassan'), findsOneWidget);
    final reviewButton = find.text('Review');
    expect(reviewButton, findsOneWidget);
    await tester.tap(reviewButton);
    await tester.pumpAndSettle();
    expect(find.text('Rate the Quality'), findsOneWidget);
    expect(find.text('Submit'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.clear));
    await tester.pumpAndSettle();
    expect(find.text('Rate the Quality'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
