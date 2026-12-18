import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_sixvalley_ecommerce/data/model/api_response.dart';
import 'package:flutter_sixvalley_ecommerce/data/model/image_full_url.dart';
import 'package:flutter_sixvalley_ecommerce/features/order_details/controllers/order_details_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/order_details/domain/models/order_details_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/product/domain/models/product_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/review/controllers/review_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/review/domain/models/review_body.dart';
import 'package:flutter_sixvalley_ecommerce/features/review/domain/services/review_service_interface.dart';
import 'package:flutter_sixvalley_ecommerce/features/review/widgets/review_dialog_widget.dart';
import 'package:flutter_sixvalley_ecommerce/features/splash/controllers/splash_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/splash/domain/models/config_model.dart';
import 'package:flutter_sixvalley_ecommerce/localization/app_localization.dart';
import 'package:flutter_sixvalley_ecommerce/main.dart' show navigatorKey;
import 'package:flutter_sixvalley_ecommerce/theme/controllers/theme_controller.dart';
import 'package:flutter_sixvalley_ecommerce/theme/light_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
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

class _FakeReviewService extends Fake implements ReviewServiceInterface {
  ApiResponseModel orderWiseResponse = ApiResponseModel.withSuccess(Response(
    requestOptions: RequestOptions(path: '/order-wise-review'),
    statusCode: 200,
    data: const [],
  ));
  int submitStatus = 200;
  int submitCalls = 0;
  ReviewBody? lastBody;
  List<File>? lastFiles;
  bool? lastUpdate;
  final List<String> orderWiseCalls = [];
  final List<String> deleteCalls = [];

  @override
  Future<dynamic> getOrderWiseReview(String productID, String orderId) async {
    orderWiseCalls.add('$productID:$orderId');
    return orderWiseResponse;
  }

  @override
  Future<dynamic> submitReview(
      ReviewBody reviewBody, List<File> files, bool update) async {
    submitCalls++;
    lastBody = reviewBody;
    lastFiles = List<File>.from(files);
    lastUpdate = update;
    return http.StreamedResponse(
        const Stream<List<int>>.empty(), submitStatus,
        reasonPhrase: submitStatus == 200 ? 'OK' : 'Server Error');
  }

  @override
  Future<dynamic> deleteOrderWiseReviewImage(String id, String name) async {
    deleteCalls.add('$id:$name');
    return ApiResponseModel.withSuccess(Response(
      requestOptions: RequestOptions(path: '/delete'),
      statusCode: 200,
      data: const {},
    ));
  }
}

class _FakeOrderDetails extends Fake
    with ChangeNotifier
    implements OrderDetailsController {
  @override
  List<OrderDetailsModel>? get orderDetails => const [];
  @override
  List<File> reviewImages = [];
  final List<String> calls = [];

  @override
  Future<ApiResponseModel> getOrderDetails(String orderID) async {
    calls.add(orderID);
    return ApiResponseModel.withSuccess(Response(
      requestOptions: RequestOptions(path: '/order-details'),
      statusCode: 200,
      data: const [],
    ));
  }
}

class _FakeTheme extends Fake with ChangeNotifier implements ThemeController {
  @override
  bool get darkTheme => false;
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

ApiResponseModel _existingReview({
  int rating = 3,
  String comment = 'قديم',
  bool withAttachment = true,
}) =>
    ApiResponseModel.withSuccess(Response(
      requestOptions: RequestOptions(path: '/order-wise-review'),
      statusCode: 200,
      data: {
        'id': 5,
        'product_id': 42,
        'customer_id': 1,
        'rating': rating,
        'comment': comment,
        'attachment_full_url': [
          if (withAttachment)
            {
              'key': 'k1',
              'path': 'https://example.test/review.png',
              'status': 200
            }
        ],
      },
    ));

OrderDetailsModel _orderDetails() => OrderDetailsModel(
      id: 1,
      productId: 42,
      qty: 2,
      price: 100,
      discount: 10,
      variant: 'Blue - L',
      productDetails: Product(
        id: 42,
        name: 'Surgical Gloves',
        thumbnailFullUrl: ImageFullUrl(
            key: 'a', path: 'https://example.test/a.png', status: 200),
      ),
    );

void main() {
  late _FakeReviewService service;
  late ReviewController review;
  late _FakeOrderDetails orderDetails;

  setUp(() {
    service = _FakeReviewService();
    review = ReviewController(reviewServiceInterface: service);
    orderDetails = _FakeOrderDetails();
  });

  tearDown(() {
    review.dispose();
    orderDetails.dispose();
  });

  void prepare(WidgetTester tester) {
    tester.view.physicalSize = const Size(500, 1500);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  }

  Widget app({required VoidCallback onOpen, void Function()? callback}) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<ReviewController>.value(value: review),
        ChangeNotifierProvider<OrderDetailsController>.value(value: orderDetails),
        ChangeNotifierProvider<ThemeController>.value(value: _FakeTheme()),
        ChangeNotifierProvider<SplashController>.value(value: _FakeSplash()),
      ],
      child: MaterialApp(
        navigatorKey: navigatorKey,
        theme: light(),
        locale: const Locale('en'),
        supportedLocales: const [Locale('en')],
        localizationsDelegates: const [
          _LabelsDelegate(),
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        home: Scaffold(
          body: Center(
            child: Builder(
              builder: (context) => TextButton(
                onPressed: () {
                  onOpen();
                  showDialog<void>(
                    context: context,
                    builder: (_) => Material(
                      color: Colors.transparent,
                      child: ReviewDialog(
                        productID: '42',
                        callback: callback,
                        orderDetailsModel: _orderDetails(),
                        orderType: 'order',
                        orderId: '99',
                      ),
                    ),
                  );
                },
                child: const Text('open-review'),
              ),
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('renders order line, stars, translated labels and existing review data',
      (tester) async {
    prepare(tester);
    service.orderWiseResponse = _existingReview(rating: 4, comment: 'قديم');
    await tester.pumpWidget(app(onOpen: () {}));
    await tester.tap(find.text('open-review'));
    await tester.pumpAndSettle();

    expect(service.orderWiseCalls, ['42:99']);
    expect(find.text('Surgical Gloves'), findsOneWidget);
    expect(find.textContaining('Qty: 2'), findsOneWidget);
    expect(find.textContaining('Blue - L'), findsOneWidget);
    expect(find.text('Rate the Quality'), findsOneWidget);
    expect(find.text('Have thoughts to share?'), findsOneWidget);
    expect(find.text('Submit'), findsOneWidget);
    expect(find.byIcon(Icons.star_rate_rounded), findsNWidgets(4));
    expect(find.byIcon(Icons.star_outline_rounded), findsOneWidget);
    expect(find.text('قديم'), findsOneWidget);
    // Existing attachment is shown with its delete button.
    expect(find.byIcon(Icons.cancel), findsOneWidget);

    // Changing the rating updates stars and controller state.
    await tester.tap(find.byIcon(Icons.star_outline_rounded));
    await tester.pump();
    expect(review.rating, 5);
    expect(find.byIcon(Icons.star_rate_rounded), findsNWidgets(5));
  });

  testWidgets('validates rating, comment and unchanged review before submitting',
      (tester) async {
    prepare(tester);
    await tester.pumpWidget(app(onOpen: () {}));
    await tester.tap(find.text('open-review'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Submit'));
    await tester.pump();
    expect(find.text('Add a rating'), findsOneWidget);
    expect(service.submitCalls, 0);

    await tester.tap(find.byIcon(Icons.star_outline_rounded).at(1));
    await tester.pump();
    expect(review.rating, 2);
    await tester.tap(find.text('Submit'));
    await tester.pump();
    expect(find.text('Write a review'), findsOneWidget);
    expect(service.submitCalls, 0);
  });

  testWidgets('existing unchanged review blocks resubmission until comment changes',
      (tester) async {
    prepare(tester);
    service.orderWiseResponse = _existingReview(rating: 3, comment: 'قديم');
    await tester.pumpWidget(app(onOpen: () {}, callback: () {}));
    await tester.tap(find.text('open-review'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Submit'));
    await tester.pump();
    expect(
        find.text('You need to modify your review before resubmitting.'),
        findsOneWidget);
    expect(service.submitCalls, 0);

    await tester.enterText(find.byType(TextFormField), 'جديد');
    await tester.pump();
    await tester.tap(find.text('Submit'));
    await tester.pumpAndSettle();
    expect(service.submitCalls, 1);
    expect(service.lastUpdate, isTrue);
    expect(service.lastBody?.id, '5');
    expect(service.lastBody?.comment, 'جديد');
    expect(service.lastBody?.rating, '3');
  });

  testWidgets('successful submit sends body, refreshes order details, closes and calls back',
      (tester) async {
    prepare(tester);
    var callbacks = 0;
    await tester.pumpWidget(app(onOpen: () {}, callback: () => callbacks++));
    await tester.tap(find.text('open-review'));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.star_outline_rounded).at(2));
    await tester.pump();
    await tester.enterText(find.byType(TextFormField), 'منتج ممتاز');
    await tester.pump();
    await tester.tap(find.text('Submit'));
    await tester.pumpAndSettle();

    expect(service.submitCalls, 1);
    expect(service.lastBody?.productId, '42');
    expect(service.lastBody?.orderId, '99');
    expect(service.lastBody?.rating, '3');
    expect(service.lastBody?.comment, 'منتج ممتاز');
    expect(service.lastBody?.id, isNull);
    expect(service.lastUpdate, isFalse);
    expect(orderDetails.calls, ['99']);
    expect(orderDetails.reviewImages, isEmpty);
    expect(find.byType(ReviewDialog), findsNothing);
    expect(callbacks, 1);
  });

  testWidgets('failed submit keeps dialog open and shows the server message',
      (tester) async {
    prepare(tester);
    service.submitStatus = 500;
    await tester.pumpWidget(app(onOpen: () {}));
    await tester.tap(find.text('open-review'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.star_outline_rounded).first);
    await tester.pump();
    await tester.enterText(find.byType(TextFormField), 'تعليق');
    await tester.pump();
    await tester.tap(find.text('Submit'));
    await tester.pumpAndSettle();

    expect(find.byType(ReviewDialog), findsOneWidget);
    expect(find.text('500 Server Error'), findsOneWidget);
    expect(orderDetails.calls, isEmpty);
  });

  testWidgets('close button pops the dialog', (tester) async {
    prepare(tester);
    await tester.pumpWidget(app(onOpen: () {}));
    await tester.tap(find.text('open-review'));
    await tester.pumpAndSettle();
    expect(find.byType(ReviewDialog), findsOneWidget);
    await tester.tap(find.byIcon(Icons.clear));
    await tester.pumpAndSettle();
    expect(find.byType(ReviewDialog), findsNothing);
  });
}
