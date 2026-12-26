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
  @override
  Future<dynamic> getOrderWiseReview(String productID, String orderId) async =>
      ApiResponseModel.withSuccess(Response(
        requestOptions: RequestOptions(path: '/order-wise-review'),
        statusCode: 200,
        data: const [],
      ));
  @override
  Future<dynamic> submitReview(
          ReviewBody reviewBody, List<File> files, bool update) async =>
      http.StreamedResponse(const Stream<List<int>>.empty(), 200);
  @override
  Future<dynamic> get(String id, {int offset = 1, int limit = 10}) =>
      throw UnimplementedError();
  @override
  Future<dynamic> deleteOrderWiseReviewImage(String id, String name) =>
      throw UnimplementedError();
  @override
  Future<dynamic> getDeliveryManReview(String orderId) =>
      throw UnimplementedError();
  @override
  Future<dynamic> submitDeliveryManReview(
          String orderId, String comment, String rating) =>
      throw UnimplementedError();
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

OrderDetailsModel _orderDetails() => OrderDetailsModel(
      id: 1,
      productId: 42,
      qty: 2,
      price: 100,
      discount: 0,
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

  Widget app({required void Function(BuildContext) onOpen}) {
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
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => onOpen(context),
              child: const Text('open-review'),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> openDialog(WidgetTester tester, {Function? callback}) async {
    tester.view.physicalSize = const Size(500, 1500);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    await tester.pumpWidget(app(onOpen: (context) {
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
    }));
    await tester.tap(find.text('open-review'));
    await tester.pumpAndSettle();
  }

  testWidgets('submitting a review without a callback closes safely',
      (tester) async {
    await openDialog(tester);
    await tester.tap(find.byIcon(Icons.star_outline_rounded).first);
    await tester.pump();
    await tester.enterText(find.byType(TextFormField), 'رائع');
    await tester.pump();
    await tester.tap(find.text('Submit'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byType(ReviewDialog), findsNothing);
    expect(orderDetails.calls, ['99']);
  });

  testWidgets('closing the dialog disposes its text controller',
      (tester) async {
    final created = <TextEditingController>{};
    final disposed = <TextEditingController>{};
    void listener(ObjectEvent event) {
      if (event.object is TextEditingController) {
        final ctrl = event.object as TextEditingController;
        if (event is ObjectCreated) {
          created.add(ctrl);
        } else if (event is ObjectDisposed) {
          disposed.add(ctrl);
        }
      }
    }

    FlutterMemoryAllocations.instance.addListener(listener);
    addTearDown(() => FlutterMemoryAllocations.instance.removeListener(listener));
    await openDialog(tester);
    expect(find.byType(ReviewDialog), findsOneWidget);
    await tester.tap(find.byIcon(Icons.clear));
    await tester.pumpAndSettle();
    expect(find.byType(ReviewDialog), findsNothing);
    expect(created, isNotEmpty);
    expect(disposed.containsAll(created), isTrue);
  });
}
