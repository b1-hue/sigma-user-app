import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_sixvalley_ecommerce/data/model/api_response.dart';
import 'package:flutter_sixvalley_ecommerce/features/order/domain/models/order_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/order_details/controllers/order_details_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/order_details/domain/models/order_details_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/order_details/widgets/delivery_man_review_dialog_widget.dart';
import 'package:flutter_sixvalley_ecommerce/features/order_details/widgets/order_amount_calculation.dart';
import 'package:flutter_sixvalley_ecommerce/features/order_details/widgets/order_payment_info_widget.dart';
import 'package:flutter_sixvalley_ecommerce/features/review/controllers/review_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/review/domain/services/review_service_interface.dart';
import 'package:flutter_sixvalley_ecommerce/features/splash/controllers/splash_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/splash/domain/models/config_model.dart';
import 'package:flutter_sixvalley_ecommerce/helper/date_converter.dart';
import 'package:flutter_sixvalley_ecommerce/helper/price_converter.dart';
import 'package:flutter_sixvalley_ecommerce/localization/app_localization.dart';
import 'package:flutter_sixvalley_ecommerce/main.dart';
import 'package:flutter_sixvalley_ecommerce/theme/controllers/theme_controller.dart';
import 'package:flutter_sixvalley_ecommerce/common/basewidget/amount_widget.dart';
import 'package:flutter_sixvalley_ecommerce/common/basewidget/custom_textfield_widget.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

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

class _FakeSplash extends Fake with ChangeNotifier implements SplashController {
  _FakeSplash({int? orderVerification})
      : _config = ConfigModel(
          currencyModel: 'single_currency',
          currencySymbolPosition: 'right',
          decimalPointSettings: 2,
          orderVerification: orderVerification,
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

class _StubOrderDetails extends Fake
    with ChangeNotifier
    implements OrderDetailsController {
  @override
  Orders? orders;
  List<OrderDetailsModel>? _orderDetails;
  @override
  List<OrderDetailsModel>? get orderDetails => _orderDetails;
  set orderDetails(List<OrderDetailsModel>? value) => _orderDetails = value;
  @override
  List<File> reviewImages = [];
  int getOrderDetailsCalls = 0;
  String? lastOrderId;
  @override
  Future<ApiResponseModel> getOrderDetails(String orderID) async {
    getOrderDetailsCalls++;
    lastOrderId = orderID;
    return ApiResponseModel.withSuccess(Response(
      requestOptions: RequestOptions(path: '/details'),
      statusCode: 200,
      data: const [],
    ));
  }
}

class _StubReviewService extends Fake implements ReviewServiceInterface {
  final List<({String orderId, String comment, String rating})> calls = [];
  int statusCode = 200;
  String? reasonPhrase;
  @override
  Future<ApiResponseModel> submitDeliveryManReview(
      String orderId, String comment, String rating) async {
    calls.add((orderId: orderId, comment: comment, rating: rating));
    if (statusCode == 200) {
      return ApiResponseModel.withSuccess(Response(
        requestOptions: RequestOptions(path: '/delivery-review'),
        statusCode: statusCode,
        data: const {'message': 'ok'},
      ));
    }
    return ApiResponseModel.withSuccess(
        _FakeStatusResponse(statusCode, reasonPhrase ?? ''));
  }
}

class _FakeStatusResponse extends Fake {
  _FakeStatusResponse(this.statusCode, this.reasonPhrase);
  int statusCode;
  String reasonPhrase;
}

String _price(double value) =>
    PriceConverter.withSymbol(value.toStringAsFixed(2), 'EGP', true);

Widget _wrap(Widget child, List<SingleChildWidget> providers,
    {Locale locale = const Locale('en'), bool scroll = true}) {
  final body = scroll ? SingleChildScrollView(child: child) : child;
  final app = MaterialApp(
    navigatorKey: navigatorKey,
    locale: locale,
    supportedLocales: const [Locale('en'), Locale('ar')],
    localizationsDelegates: const [
      _TestLabelsDelegate(),
      ...GlobalMaterialLocalizations.delegates,
    ],
    home: Scaffold(body: body),
  );
  return providers.isEmpty ? app : MultiProvider(providers: providers, child: app);
}

OrderDetailsModel _line({
  int id = 11,
  double price = 50,
  int qty = 2,
  double discount = 5,
  String productType = 'physical',
  Map<String, dynamic>? order,
  Map<String, dynamic>? latestEditHistory,
}) =>
    OrderDetailsModel.fromJson({
      'id': id,
      'order_id': 100,
      'product_id': 1,
      'seller_id': 1,
      'qty': qty,
      'price': price.toString(),
      'tax': '0',
      'tax_model': 'exclude',
      'discount': discount.toString(),
      'product_details': {
        'id': 1,
        'name': 'QA Product',
        'slug': 'qa-product',
        'product_type': productType,
      },
      'order': order ??
          {
            'is_shipping_free': 0,
            'order_status': 'processing',
            'refer_and_earn_discount': 0,
            'edited_status': 0,
          },
      if (latestEditHistory != null) 'latest_edit_history': latestEditHistory,
    });

Orders _order({
  int id = 100,
  String orderType = 'regular',
  String? orderAmount,
  String shippingCost = '15',
  String discountAmount = '0',
  String? extraDiscount,
  String? extraDiscountType,
  String? paidAmount,
  String? totalTaxAmount,
  String? taxModel,
  String? bringChangeAmount,
  String? createdAt = '2026-11-08T10:30:00.000Z',
  String? verificationCode,
  String? orderStatus = 'processing',
  String? paymentStatus = 'paid',
  String? paymentMethod = 'cash_on_delivery',
}) =>
    Orders.fromJson({
      'id': id,
      'customer_id': 99,
      'order_status': orderStatus,
      'payment_status': paymentStatus,
      'payment_method': paymentMethod,
      'order_type': orderType,
      'order_amount': orderAmount,
      'shipping_cost': shippingCost,
      'discount_amount': discountAmount,
      'extra_discount': extraDiscount,
      'extra_discount_type': extraDiscountType,
      'paid_amount': paidAmount,
      'total_tax_amount': totalTaxAmount,
      'tax_model': taxModel,
      'bring_change_amount': bringChangeAmount,
      'created_at': createdAt,
      'verification_code': verificationCode,
      'is_guest': 0,
      'billing_address_data': '',
    });

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('OrderAmountCalculation', () {
    testWidgets('regular order shows subtotal, shipping, discount, tax and computed total',
        (tester) async {
      final orderDetails = _StubOrderDetails()
        ..orderDetails = [_line()]
        ..orders = _order(
            orderType: 'regular',
            orderAmount: null,
            shippingCost: '15',
            discountAmount: '0',
            totalTaxAmount: '10',
            taxModel: 'include');
      await tester.pumpWidget(_wrap(
        OrderAmountCalculation(
          itemTotalAmount: 100,
          discount: 5,
          eeDiscount: 0,
          tax: 10,
          shippingCost: 15,
          referAndEarnDiscount: 0,
          orderProvider: orderDetails,
        ),
        [
          ChangeNotifierProvider<SplashController>.value(value: _FakeSplash()),
          ChangeNotifierProvider<OrderDetailsController>.value(value: orderDetails),
        ],
      ));

      expect(find.text('Billing Summery'), findsOneWidget);
      expect(find.text('Sub Total'), findsOneWidget);
      expect(find.text('Shipping Fee'), findsOneWidget);
      expect(find.text('Discount'), findsOneWidget);
      expect(find.text('Tax'), findsOneWidget);
      expect(find.text('Total (Tax: inc.)'), findsOneWidget);
      expect(find.text('Extra discount'), findsNothing);
      expect(find.text('Paid Amount'), findsNothing);
      expect(find.text('Due'), findsNothing);
      expect(find.text('Amount to Return'), findsNothing);
      expect(find.text(_price(100)), findsOneWidget);
      expect(find.text(_price(15)), findsOneWidget);
      expect(find.text(_price(5)), findsOneWidget);
      expect(find.text(_price(10)), findsOneWidget);
      expect(find.text(_price(120)), findsOneWidget);
    });

    testWidgets('POS order without eeDiscount does not throw on the change amount formula',
        (tester) async {
      final orderDetails = _StubOrderDetails()
        ..orderDetails = [_line()]
        ..orders = _order(
          orderType: 'POS',
          orderAmount: null,
          shippingCost: '15',
          discountAmount: '3',
          extraDiscount: '0',
          extraDiscountType: 'amount',
          paidAmount: '200',
          totalTaxAmount: '10',
        );
      await tester.pumpWidget(_wrap(
        OrderAmountCalculation(
          itemTotalAmount: 100,
          discount: 5,
          tax: 10,
          shippingCost: 15,
          referAndEarnDiscount: 0,
          orderProvider: orderDetails,
        ),
        [
          ChangeNotifierProvider<SplashController>.value(value: _FakeSplash()),
          ChangeNotifierProvider<OrderDetailsController>.value(value: orderDetails),
        ],
      ));

      expect(tester.takeException(), isNull);
      expect(find.text('Change Amount'), findsOneWidget);
      expect(find.text(_price(117)), findsOneWidget);
      expect(find.text(_price(83)), findsOneWidget);
    });

    testWidgets('provided order amount wins over the computed formula', (tester) async {
      final orderDetails = _StubOrderDetails()
        ..orderDetails = [_line()]
        ..orders = _order(orderAmount: '99.99', shippingCost: '15', totalTaxAmount: '10');
      await tester.pumpWidget(_wrap(
        OrderAmountCalculation(
          itemTotalAmount: 100,
          discount: 5,
          eeDiscount: 0,
          tax: 10,
          shippingCost: 15,
          referAndEarnDiscount: 0,
          orderProvider: orderDetails,
        ),
        [
          ChangeNotifierProvider<SplashController>.value(value: _FakeSplash()),
          ChangeNotifierProvider<OrderDetailsController>.value(value: orderDetails),
        ],
      ));

      expect(find.text(_price(99.99)), findsOneWidget);
      expect(find.text(_price(120)), findsNothing);
    });

    testWidgets('POS order hides shipping and shows extra discounts, paid and change amounts',
        (tester) async {
      final orderDetails = _StubOrderDetails()
        ..orderDetails = [_line()]
        ..orders = _order(
          orderType: 'POS',
          orderAmount: null,
          shippingCost: '15',
          discountAmount: '3',
          extraDiscount: '12.5',
          extraDiscountType: 'amount',
          paidAmount: '200',
          totalTaxAmount: '10',
        );
      await tester.pumpWidget(_wrap(
        OrderAmountCalculation(
          itemTotalAmount: 100,
          discount: 5,
          eeDiscount: 12.5,
          tax: 10,
          shippingCost: 15,
          referAndEarnDiscount: 0,
          orderProvider: orderDetails,
        ),
        [
          ChangeNotifierProvider<SplashController>.value(value: _FakeSplash()),
          ChangeNotifierProvider<OrderDetailsController>.value(value: orderDetails),
        ],
      ));

      expect(find.text('Shipping Fee'), findsNothing);
      expect(find.text('Extra discount'), findsNWidgets(2));
      expect(find.text(_price(12.5)), findsOneWidget);
      expect(find.text(_price(3)), findsOneWidget);
      expect(find.text('Paid Amount'), findsOneWidget);
      expect(find.text(_price(200)), findsOneWidget);
      expect(find.text('Change Amount'), findsOneWidget);
      expect(find.text(_price(95.5)), findsOneWidget);
      expect(find.text('Total '), findsOneWidget);
      expect(find.text(_price(104.5)), findsOneWidget);
    });

    testWidgets('edited order shows notice, due and return rows with paid/returned state',
        (tester) async {
      final orderDetails = _StubOrderDetails()
        ..orderDetails = [
          _line(
            order: {
              'is_shipping_free': 0,
              'order_status': 'processing',
              'refer_and_earn_discount': 0,
              'edited_status': 1,
            },
            latestEditHistory: {
              'id': 1,
              'order_due_amount': '30',
              'order_due_payment_status': 'paid',
              'order_return_amount': '20',
              'order_return_payment_status': 'pending',
            },
          )
        ]
        ..orders = _order(
            orderAmount: '120', shippingCost: '15', discountAmount: '0', totalTaxAmount: '10');
      Widget buildCalculation() => _wrap(
            OrderAmountCalculation(
              itemTotalAmount: 100,
              discount: 5,
              eeDiscount: 0,
              tax: 10,
              shippingCost: 15,
              referAndEarnDiscount: 0,
              orderProvider: orderDetails,
            ),
            [
              ChangeNotifierProvider<SplashController>.value(value: _FakeSplash()),
              ChangeNotifierProvider<OrderDetailsController>.value(value: orderDetails),
            ],
          );
      await tester.pumpWidget(buildCalculation());

      expect(find.text('#Note : Total bill has been updated after the edits.'), findsOneWidget);
      expect(find.text('Paid Amount'), findsNWidgets(2));
      expect(find.text('Due'), findsOneWidget);
      expect(find.text('Amount to Return'), findsOneWidget);
      expect(find.text(_price(90)), findsOneWidget);
      expect(find.text(_price(30)), findsOneWidget);
      expect(find.text(_price(110)), findsOneWidget);
      expect(find.text(_price(20)), findsOneWidget);
      final dueWidget = tester.widget<AmountWidget>(
          find.byWidgetPredicate((widget) => widget is AmountWidget && widget.title == 'Due'));
      expect(dueWidget.isPaid, isTrue);
      final returnWidget = tester.widget<AmountWidget>(find.byWidgetPredicate(
          (widget) => widget is AmountWidget && widget.title == 'Amount to Return'));
      expect(returnWidget.isReturned, isFalse);

      orderDetails.orderDetails = [
        _line(
          order: {
            'is_shipping_free': 0,
            'order_status': 'processing',
            'refer_and_earn_discount': 0,
            'edited_status': 1,
          },
          latestEditHistory: {
            'id': 1,
            'order_due_amount': '0',
            'order_return_amount': '20',
            'order_return_payment_status': 'returned',
          },
        )
      ];
      await tester.pumpWidget(buildCalculation());
      await tester.pump();
      final returnedWidget = tester.widget<AmountWidget>(find.byWidgetPredicate(
          (widget) => widget is AmountWidget && widget.title == 'Amount to Return'));
      expect(returnedWidget.isReturned, isTrue);
    });
  });

  group('OrderPaymentInfoWidget', () {
    Widget paymentInfo(_StubOrderDetails orderDetails, {int? orderVerification}) {
      return _wrap(
        const OrderPaymentInfoWidget(),
        [
          ChangeNotifierProvider<SplashController>.value(
              value: _FakeSplash(orderVerification: orderVerification)),
          ChangeNotifierProvider<OrderDetailsController>.value(value: orderDetails),
        ],
      );
    }

    testWidgets('regular order shows date and type without verification or change request',
        (tester) async {
      final orderDetails = _StubOrderDetails()
        ..orders = _order(
          orderType: 'regular',
          verificationCode: '4821',
          createdAt: '2026-11-08T10:30:00.000Z',
        );
      await tester.pumpWidget(paymentInfo(orderDetails, orderVerification: 0));

      expect(find.text('Order Date'), findsOneWidget);
      expect(
          find.text(DateConverter.localDateToIsoStringAMPMOrder(
              DateTime.parse('2026-11-08T10:30:00.000Z'))),
          findsOneWidget);
      expect(find.text('Order Type'), findsOneWidget);
      expect(find.text('Regular'), findsOneWidget);
      expect(find.text('Order Verification Code'), findsNothing);
      expect(find.text('4821'), findsNothing);
      expect(find.text('Change Request'), findsNothing);
    });

    testWidgets('missing or malformed order date renders without throwing', (tester) async {
      final missingDate = _StubOrderDetails()..orders = _order(createdAt: null);
      await tester.pumpWidget(paymentInfo(missingDate));
      expect(tester.takeException(), isNull);
      expect(find.text('Order Date'), findsOneWidget);

      final malformedDate = _StubOrderDetails()..orders = _order(createdAt: 'not-a-date');
      await tester.pumpWidget(paymentInfo(malformedDate));
      expect(tester.takeException(), isNull);
      expect(find.text('Order Date'), findsOneWidget);
    });

    testWidgets('verification code appears only for verified non-POS orders', (tester) async {
      final regular = _StubOrderDetails()
        ..orders = _order(orderType: 'regular', verificationCode: '4821');
      await tester.pumpWidget(paymentInfo(regular, orderVerification: 1));
      expect(find.text('Order Verification Code'), findsOneWidget);
      expect(find.text('4821'), findsOneWidget);
      expect(find.text('Regular'), findsOneWidget);

      final pos = _StubOrderDetails()
        ..orders = _order(orderType: 'POS', verificationCode: '9999');
      await tester.pumpWidget(paymentInfo(pos, orderVerification: 1));
      expect(find.text('POS Order'), findsOneWidget);
      expect(find.text('Order Verification Code'), findsNothing);
      expect(find.text('9999'), findsNothing);

      final unverified = _StubOrderDetails()
        ..orders = _order(orderType: 'regular', verificationCode: '7777');
      await tester.pumpWidget(paymentInfo(unverified, orderVerification: 0));
      expect(find.text('Order Verification Code'), findsNothing);
      expect(find.text('7777'), findsNothing);
    });

    testWidgets('change request renders the formatted bring-change amount only when positive',
        (tester) async {
      final orderDetails = _StubOrderDetails()
        ..orders = _order(bringChangeAmount: '50.5');
      await tester.pumpWidget(paymentInfo(orderDetails));

      expect(find.text('Change Request'), findsOneWidget);
      final richText = tester.widget<RichText>(find.byWidgetPredicate((widget) =>
          widget is RichText && widget.text.toPlainText().contains('Please bring ')));
      expect(richText.text.toPlainText(), contains('Please bring '));
      expect(richText.text.toPlainText(), contains(_price(50.5)));
      expect(richText.text.toPlainText(), contains(' in change when making the delivery'));

      final zero = _StubOrderDetails()..orders = _order(bringChangeAmount: '0');
      await tester.pumpWidget(paymentInfo(zero));
      expect(find.text('Change Request'), findsNothing);
    });
  });

  group('DeliveryManReviewDialogWidget', () {
    DeliveryMan deliveryMan() =>
        DeliveryMan(fName: 'Ali', lName: 'Hassan', imageFullUrl: null);

    Future<void> openDialog(
      WidgetTester tester, {
      required DeliveryManReviewDialogWidget dialog,
      required _StubProviders providers,
    }) async {
      await tester.pumpWidget(_wrap(
        Builder(
          builder: (context) => ElevatedButton(
            onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) => Scaffold(
                    body: Center(child: SingleChildScrollView(child: dialog))))),
            child: const Text('OPEN'),
          ),
        ),
        providers.build(),
        scroll: false,
      ));
      await tester.tap(find.text('OPEN'));
      await tester.pumpAndSettle();
    }

    testWidgets('existing review is prefilled, unchanged is rejected, and a changed review submits',
        (tester) async {
      final service = _StubReviewService();
      final review = ReviewController(reviewServiceInterface: service);
      addTearDown(review.dispose);
      final orderDetails = _StubOrderDetails();
      var callbacks = 0;
      final dialog = DeliveryManReviewDialogWidget(
        callback: () => callbacks++,
        existingDeliveryManReview: DeliveryManReview(
          id: 1,
          rating: 4,
          comment: 'Great delivery',
        ),
        orderId: '100',
        deliverymanAssignedAt: '2026-11-08T10:30:00.000Z',
        deliveryMan: deliveryMan(),
      );
      final providers = _StubProviders(review, orderDetails);
      await openDialog(tester, dialog: dialog, providers: providers);

      expect(review.rating, 4);
      expect(find.text('Ali Hassan'), findsOneWidget);
      expect(find.text('Very Good!'), findsOneWidget);
      expect(find.byIcon(Icons.star_rate_rounded), findsNWidgets(4));
      expect(find.byIcon(Icons.star_outline_rounded), findsNWidgets(1));
      expect(find.text('Delivery man'), findsOneWidget);
      expect(find.text('Rate the Quality'), findsOneWidget);
      expect(find.text('Have thoughts to share?'), findsOneWidget);
      expect(find.text('Submit'), findsOneWidget);
      final field = tester.widget<CustomTextFieldWidget>(find.byType(CustomTextFieldWidget));
      expect(field.controller!.text, 'Great delivery');
      expect(find.textContaining('Assign'), findsOneWidget);

      await tester.tap(find.text('Submit'));
      await tester.pump();
      expect(find.text('You need to modify your review before resubmitting.'), findsOneWidget);
      expect(service.calls, isEmpty);

      await tester.tap(find.byIcon(Icons.star_rate_rounded).at(1));
      await tester.pump();
      expect(review.rating, 2);
      expect(find.text('Bad!'), findsOneWidget);

      await tester.tap(find.text('Submit'));
      await tester.pumpAndSettle();
      expect(service.calls.single.orderId, '100');
      expect(service.calls.single.comment, 'Great delivery');
      expect(service.calls.single.rating, '2');
      expect(orderDetails.getOrderDetailsCalls, 1);
      expect(orderDetails.lastOrderId, '100');
      expect(callbacks, 1);
      expect(find.text('Submit'), findsNothing);
    });

    testWidgets('successful review submission without a callback does not throw',
        (tester) async {
      final service = _StubReviewService();
      final review = ReviewController(reviewServiceInterface: service);
      addTearDown(review.dispose);
      final orderDetails = _StubOrderDetails();
      final dialog = DeliveryManReviewDialogWidget(
        orderId: '300',
        deliveryMan: deliveryMan(),
      );
      final providers = _StubProviders(review, orderDetails);
      await openDialog(tester, dialog: dialog, providers: providers);

      await tester.tap(find.byIcon(Icons.star_outline_rounded).at(2));
      await tester.pump();
      await tester.enterText(find.byType(TextField), 'Good service');
      await tester.pump();
      await tester.tap(find.text('Submit'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(service.calls.single.orderId, '300');
      expect(service.calls.single.rating, '3');
      expect(orderDetails.getOrderDetailsCalls, 1);
      expect(find.text('Submit'), findsNothing);
    });

    testWidgets('validation blocks missing rating or comment and surfaces provider failure errors',
        (tester) async {
      final service = _StubReviewService()
        ..statusCode = 400
        ..reasonPhrase = 'Bad Request';
      final review = ReviewController(reviewServiceInterface: service);
      addTearDown(review.dispose);
      final orderDetails = _StubOrderDetails();
      var callbacks = 0;
      final dialog = DeliveryManReviewDialogWidget(
        callback: () => callbacks++,
        orderId: '200',
        deliveryMan: deliveryMan(),
      );
      final providers = _StubProviders(review, orderDetails);
      await openDialog(tester, dialog: dialog, providers: providers);

      await tester.tap(find.text('Submit'));
      await tester.pump();
      expect(find.text('Add a rating'), findsOneWidget);
      expect(service.calls, isEmpty);

      await tester.tap(find.byIcon(Icons.star_outline_rounded).at(2));
      await tester.pump();
      expect(review.rating, 3);
      expect(find.text('Good!'), findsOneWidget);

      await tester.tap(find.text('Submit'));
      await tester.pump();
      expect(find.text('Write a review'), findsOneWidget);
      expect(service.calls, isEmpty);

      final field = tester.widget<CustomTextFieldWidget>(find.byType(CustomTextFieldWidget));
      await tester.enterText(find.byType(TextField), 'Arrived on time');
      await tester.pump();
      expect(field.controller!.text, 'Arrived on time');

      await tester.tap(find.text('Submit'));
      await tester.pumpAndSettle();
      expect(service.calls.single.orderId, '200');
      expect(service.calls.single.comment, 'Arrived on time');
      expect(service.calls.single.rating, '3');
      expect(find.text('400 Bad Request'), findsOneWidget);
      expect(callbacks, 0);
      expect(find.text('Submit'), findsOneWidget);
    });
  });
}

class _StubProviders {
  _StubProviders(this.review, this.orderDetails);
  final ReviewController review;
  final _StubOrderDetails orderDetails;
  List<SingleChildWidget> build() => [
        ChangeNotifierProvider<ReviewController>.value(value: review),
        ChangeNotifierProvider<OrderDetailsController>.value(value: orderDetails),
        ChangeNotifierProvider<ThemeController>.value(value: _FakeTheme()),
        ChangeNotifierProvider<SplashController>.value(value: _FakeSplash()),
      ];
}
