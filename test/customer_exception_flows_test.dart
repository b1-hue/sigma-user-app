import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:flutter_sixvalley_ecommerce/data/datasource/remote/dio/dio_client.dart';
import 'package:flutter_sixvalley_ecommerce/data/model/api_response.dart';
import 'package:flutter_sixvalley_ecommerce/di_container.dart' as di;
import 'package:flutter_sixvalley_ecommerce/features/address/controllers/address_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/address/domain/models/address_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/auth/controllers/auth_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/cart/controllers/cart_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/checkout/controllers/checkout_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/credit_products/screens/credit_products_screen.dart';
import 'package:flutter_sixvalley_ecommerce/features/medical_device/domain/medical_device.dart';
import 'package:flutter_sixvalley_ecommerce/features/medical_device/screens/medical_device_details_screen.dart';
import 'package:flutter_sixvalley_ecommerce/features/offline_payment/domain/models/offline_payment_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/offline_payment/screens/offline_payment_screen.dart';
import 'package:flutter_sixvalley_ecommerce/features/order/domain/models/order_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/order_details/controllers/order_details_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/order_details/widgets/customer_order_summary.dart';
import 'package:flutter_sixvalley_ecommerce/features/product/domain/models/product_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/product_details/domain/models/product_details_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/profile/controllers/profile_contrroller.dart';
import 'package:flutter_sixvalley_ecommerce/features/refund/controllers/refund_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/refund/domain/models/refund_result_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/refund/domain/services/refund_service_interface.dart';
import 'package:flutter_sixvalley_ecommerce/features/refund/widgets/refund_request_widget.dart';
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

class _FakeRefundService implements RefundServiceInterface {
  final Map<int, Completer<ApiResponseModel>> infoCalls = {};
  final Map<int, Completer<ApiResponseModel>> resultCalls = {};
  final List<Completer<http.StreamedResponse>> submitCalls = [];
  bool throwOnSubmit = false;

  @override
  Future<ApiResponseModel> getRefundInfo(int? orderDetailsId) {
    final c = Completer<ApiResponseModel>();
    infoCalls[orderDetailsId ?? -1] = c;
    return c.future;
  }

  @override
  Future<ApiResponseModel> getRefundResult(int? orderDetailsId) {
    final c = Completer<ApiResponseModel>();
    resultCalls[orderDetailsId ?? -1] = c;
    return c.future;
  }

  @override
  Future<http.StreamedResponse> refundRequest(
    int? orderDetailsId,
    double? amount,
    String refundReason,
    List<XFile?> file,
  ) async {
    if (throwOnSubmit) throw Exception('network timeout');
    final c = Completer<http.StreamedResponse>();
    submitCalls.add(c);
    return c.future;
  }
}

class _FakeDioClient extends Fake implements DioClient {
  Future<Response> Function(String uri, Map<String, dynamic>? query)? onGet;
  Future<Response> Function(String uri, dynamic data)? onPost;
  final List<String> postPaths = [];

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
    return onPost!(uri, data);
  }
}

class _FakeAuth extends Fake with ChangeNotifier implements AuthController {
  _FakeAuth({this.loggedIn = true});
  final bool loggedIn;
  @override
  bool isLoggedIn() => loggedIn;
}

class _FakeSplash extends Fake with ChangeNotifier implements SplashController {
  @override
  ConfigModel get configModel => ConfigModel(
        currencySymbolPosition: 'right',
        decimalPointSettings: 2,
      );
  @override
  CurrencyList get myCurrency =>
      CurrencyList(symbol: 'ج.م', exchangeRate: 1.0, code: 'EGP');
}

class _FakeTheme extends Fake with ChangeNotifier implements ThemeController {
  @override
  bool get darkTheme => false;
}

class _FakeCart extends Fake with ChangeNotifier implements CartController {
  int reloads = 0;
  @override
  Future<ApiResponseModel> getCartData(BuildContext context,
      {bool reload = true}) async {
    reloads++;
    return ApiResponseModel.withSuccess(Response(
      requestOptions: RequestOptions(path: '/cart'),
      statusCode: 200,
      data: const [],
    ));
  }
}

class _FakeOrderDetails extends Fake
    with ChangeNotifier
    implements OrderDetailsController {
  @override
  Future<ApiResponseModel> getOrderDetails(String orderID) async =>
      ApiResponseModel.withSuccess(_ok('/order-details', const []));
}

class _FakeCheckout extends Fake with ChangeNotifier implements CheckoutController {
  _FakeCheckout({
    this.offlinePaymentModel,
    this.isLoading = false,
  });

  @override
  OfflinePaymentModel? offlinePaymentModel;
  @override
  int offlineMethodSelectedIndex = 0;
  @override
  bool isLoading;
  @override
  int? addressIndex = 0;
  @override
  String selectedTransferChannel = 'wallet';
  @override
  List<String?> keyList = ['sender_name', 'sender_identifier'];
  @override
  List<TextEditingController> inputFieldControllerList = [
    TextEditingController(text: 'Ahmed'),
    TextEditingController(text: '01012345678'),
  ];
  @override
  TextEditingController orderNoteController = TextEditingController();

  int placeOrderCalls = 0;
  String? lastAddressId;
  String? lastSenderIdentifier;

  @override
  Future<void> placeOrder({
    required Function callback,
    String? addressID,
    String? couponCode,
    String? couponAmount,
    String? billingAddressId,
    String? orderNote,
    String? transactionId,
    String? paymentNote,
    String? senderName,
    String? senderIdentifier,
    String? paymentProofPath,
    int? id,
    String? name,
    bool isfOffline = false,
    bool wallet = false,
  }) async {
    placeOrderCalls++;
    lastAddressId = addressID;
    lastSenderIdentifier = senderIdentifier;
  }
}

class _FakeAddress extends Fake with ChangeNotifier implements AddressController {
  @override
  List<AddressModel>? addressList;
}

class _FakeProfile extends Fake with ChangeNotifier implements ProfileController {}

Response _ok(String path, dynamic data) => Response(
      requestOptions: RequestOptions(path: path),
      statusCode: 200,
      data: data,
    );

Widget _appShell(Widget home, {Locale locale = const Locale('ar')}) {
  return MultiProvider(
    providers: [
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

void main() {
  tearDown(() async {
    if (di.sl.isRegistered<DioClient>()) {
      await di.sl.unregister<DioClient>();
    }
  });

  group('Batch 17: Returns, refunds and failed delivery UI', () {
    test('RefundController releases loading on errors, blocks duplicate submit and preserves images on failure',
        () async {
      final service = _FakeRefundService();
      final controller = RefundController(refundServiceInterface: service);
      addTearDown(controller.dispose);

      // 1. Offline getRefundReqInfo releases isRefund and records error.
      final infoA = controller.getRefundReqInfo(10);
      final infoB = controller.getRefundReqInfo(11);
      expect(controller.isRefund, isTrue);
      service.infoCalls[11]!.complete(ApiResponseModel.withSuccess(_ok('/refund', {
        'already_requested': true,
        'refund': {'refund_amount': 125.0, 'product_price': 125.0, 'quntity': 1},
      })));
      await infoB;
      expect(controller.isRefund, isFalse);
      expect(controller.isRefundRequestedFor(11), isTrue);

      // Late stale response for 10 cannot overwrite 11.
      service.infoCalls[10]!.complete(ApiResponseModel.withError('offline'));
      await infoA;
      expect(controller.getSelectedOrderDetailsId, 11);
      expect(controller.isRefundRequestedFor(11), isTrue);

      // Failing getRefundReqInfo releases spinner cleanly.
      final failInfo = controller.getRefundReqInfo(12);
      service.infoCalls[12]!.complete(ApiResponseModel.withError('server 500'));
      await failInfo;
      expect(controller.isRefund, isFalse);
      expect(controller.refundError, isNotNull);

      // 2. Duplicate submit guard & image preservation on non-200 / thrown exception.
      controller.refundImage.add(XFile('proof.png'));
      final submit1 = controller.refundRequest('100', 11, 125.0, 'Damaged');
      final dup = await controller.refundRequest('100', 11, 125.0, 'Damaged');
      expect(dup.statusCode, 409);
      expect(service.submitCalls.length, 1);

      service.submitCalls.single
          .complete(http.StreamedResponse(const Stream.empty(), 422));
      final res1 = await submit1;
      expect(res1.statusCode, 422);
      expect(controller.isLoading, isFalse);
      expect(controller.refundImage.length, 1); // preserved for retry

      // Exception during submit still releases isLoading.
      service.throwOnSubmit = true;
      final resErr = await controller.refundRequest('100', 11, 125.0, 'Damaged');
      expect(resErr.statusCode, 500);
      expect(controller.isLoading, isFalse);
      expect(controller.refundImage.length, 1);

      // 3. getRefundResult releases loading on error.
      final resultCall = controller.getRefundResult(
          _DummyContext(), 11);
      service.resultCalls[11]!.complete(ApiResponseModel.withError('offline'));
      await resultCall;
      expect(controller.isLoading, isFalse);
      expect(controller.refundResultModel, isNull);
    });

    testWidgets('RefundRequestWidget handles null refund fields safely without crashing',
        (tester) async {
      final service = _FakeRefundService();
      final controller = RefundController(refundServiceInterface: service);
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        ChangeNotifierProvider<RefundController>.value(
          value: controller,
          child: _appShell(
            const RefundRequestWidget(orderDetailsId: 44, orderId: '500'),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      await tester.enterText(find.byType(TextField), 'Product arrived broken');
      await tester.tap(find.text('إرسال الطلب'));
      await tester.pump();
      // Blocked gracefully because refundInfoModel is null (no null-check crash).
      expect(service.submitCalls, isEmpty);
      expect(tester.takeException(), isNull);
    });

    testWidgets('CustomerOrderSummary renders failed delivery and returned shipment stages from server',
        (tester) async {
      final order = Orders.fromJson({
        'id': 901,
        'order_status': 'failed',
        'customer_status': 'failed',
        'customer_status_label': 'تعذر التسليم',
        'customer_payment_status_label': 'مدفوع',
        'customer_payment_method_label': 'رصيد المحفظة',
        'tracking_steps': [
          {'key': 'review', 'label': 'قيد المراجعة', 'state': 'done'},
          {'key': 'failed', 'label': 'تعذر التسليم', 'state': 'current'},
        ],
        'shipments': [
          {
            'order_id': 901,
            'number': 1,
            'customer_status': 'failed',
            'customer_status_label': 'تعذر التسليم',
            'items': [
              {'name': 'Thermometer', 'qty': 2}
            ],
          },
          {
            'order_id': 902,
            'number': 2,
            'customer_status': 'returned',
            'customer_status_label': 'تم الإرجاع',
            'items': [
              {'name': 'Gloves', 'qty': 1}
            ],
          },
        ],
      });

      await tester.pumpWidget(
        _appShell(Scaffold(body: SingleChildScrollView(child: CustomerOrderSummary(order: order)))),
      );
      expect(find.text('تعذر التسليم'), findsWidgets);
      expect(find.text('تم الإرجاع'), findsOneWidget);
      expect(find.text('رصيد المحفظة'), findsOneWidget);
      expect(find.text('شحنة 1'), findsOneWidget);
      expect(find.text('شحنة 2'), findsOneWidget);

      await tester.tap(find.text('شحنة 2'));
      await tester.pumpAndSettle();
      expect(find.text('Gloves'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('Batch 20: Medical devices inspection, report and credit limit gates', () {
    test('MedicalDevice rejects fractional/zero IDs and accepts integral IDs', () {
      expect(() => MedicalDevice.fromJson({'id': 7.8, 'name': 'ECG'}),
          throwsFormatException);
      expect(() => MedicalDevice.fromJson({'id': 0, 'name': 'ECG'}),
          throwsFormatException);
      expect(MedicalDevice.fromJson({'id': '3', 'name': 'ECG'}).id, 3);
    });

    testWidgets(
        'MedicalDeviceDetailsScreen shows insufficient balance warning, confirms inspection payment and handles 422 credit limit refusal',
        (tester) async {
      tester.view.physicalSize = const Size(390, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
      final dio = _FakeDioClient();
      di.sl.registerSingleton<DioClient>(dio);
      final toasts = <String>[];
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
      addTearDown(() {
        tester.binding.defaultBinaryMessenger
            .setMockMethodCallHandler(toastChannel, null);
      });

      var stage = 0;
      dio.onGet = (uri, _) async {
        if (stage == 0) {
          return _ok(uri, {
            'device': {
              'id': 1,
              'name': 'Ultrasound Pro',
              'price': 50000,
              'report_price': 500,
              'condition': 'used',
            },
            'signed_in': true,
            'wallet_balance': 200,
            'cart_state': 'unavailable',
          });
        }
        if (stage == 1) {
          return _ok(uri, {
            'device': {
              'id': 1,
              'name': 'Ultrasound Pro',
              'price': 50000,
              'report_price': 500,
              'condition': 'used',
            },
            'signed_in': true,
            'wallet_balance': 1000,
            'cart_state': 'unavailable',
          });
        }
        return _ok(uri, {
          'device': {
            'id': 1,
            'name': 'Ultrasound Pro',
            'price': 50000,
            'report_price': 500,
            'condition': 'used',
          },
          'signed_in': true,
          'wallet_balance': 500,
          'request': {
            'step': 4,
            'via_cart': true,
            'steps': ['تم الدفع', 'جاري الفحص', 'تم التقرير', 'جاهز للشراء'],
          },
          'cart_state': 'available',
        });
      };

      dio.onPost = (uri, data) async {
        if (uri.endsWith('/report-payment')) {
          stage = 2;
          return _ok(uri, {'message': 'تم دفع رسوم الكشف ويتم مراجعة طلبك.'});
        }
        throw DioException(
          requestOptions: RequestOptions(path: uri),
          response: Response(
            requestOptions: RequestOptions(path: uri),
            statusCode: 422,
            data: {'message': 'جدّد حدك الائتماني أو رقّي باقتك'},
          ),
        );
      };

      await tester.pumpWidget(_appShell(const MedicalDeviceDetailsScreen(deviceId: 1)));
      await tester.pumpAndSettle();
      expect(find.text('Ultrasound Pro'), findsWidgets);

      // Balance 200 < fee 500 -> top-up sheet shown.
      await tester.ensureVisible(find.text('اطلب الكشف والتقرير الفني'));
      await tester.tap(find.text('اطلب الكشف والتقرير الفني'));
      await tester.pumpAndSettle();
      expect(find.text('اشحن محفظتك'), findsOneWidget);
      await tester.tap(find.text('إلغاء'));
      await tester.pumpAndSettle();

      // Reload with sufficient balance 1000 -> confirm inspection payment.
      stage = 1;
      await tester.pumpWidget(_appShell(const MedicalDeviceDetailsScreen(deviceId: 2)));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('اطلب الكشف والتقرير الفني'));
      await tester.tap(find.text('اطلب الكشف والتقرير الفني'));
      await tester.pumpAndSettle();
      expect(find.text('تأكيد وخصم من المحفظة'), findsOneWidget);
      await tester.tap(find.text('تأكيد وخصم من المحفظة'));
      await tester.pumpAndSettle();
      expect(dio.postPaths, contains('/api/v1/medical-devices/1/report-payment'));

      // Step 4 available -> tapping add to cart surfaces 422 credit-limit message cleanly.
      await tester.ensureVisible(find.text('أضف الجهاز لسلة المشتريات'));
      expect(find.text('أضف الجهاز لسلة المشتريات'), findsOneWidget);
      await tester.tap(find.text('أضف الجهاز لسلة المشتريات'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      expect(dio.postPaths, contains('/api/v1/medical-devices/1/add-to-cart'));
      expect(toasts, contains('جدّد حدك الائتماني أو رقّي باقتك'));
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });

  group('Batch 16: Offline payment interruption and bounds safety', () {
    testWidgets('OfflinePaymentScreen handles missing methods safely and guards duplicate submit while loading',
        (tester) async {
      final checkout = _FakeCheckout(offlinePaymentModel: null, isLoading: true);
      final address = _FakeAddress()..addressList = [AddressModel(id: 7)];
      addTearDown(() {
        for (final c in checkout.inputFieldControllerList) {
          c.dispose();
        }
        checkout.orderNoteController.dispose();
      });

      Widget wrap() => MultiProvider(
            providers: [
              ChangeNotifierProvider<CheckoutController>.value(value: checkout),
              ChangeNotifierProvider<AddressController>.value(value: address),
              ChangeNotifierProvider<ProfileController>.value(
                  value: _FakeProfile()),
            ],
            child: _appShell(
              OfflinePaymentScreen(payableAmount: 325, callback: () {}),
            ),
          );

      // Missing offlinePaymentModel renders progress safely instead of null crash.
      await tester.pumpWidget(wrap());
      expect(find.byType(CircularProgressIndicator), findsWidgets);
      expect(tester.takeException(), isNull);

      // Out-of-bounds offlineMethodSelectedIndex & addressIndex handled safely; loading blocks duplicate submit.
      checkout.offlinePaymentModel = OfflinePaymentModel(offlineMethods: [
        OfflineMethods(
          id: 1,
          methodName: 'Wallet',
          methodFields: const [],
          methodInformations: [
            MethodInformations(
              customerInput: 'sender_name',
              customerPlaceholder: 'Sender name',
              isRequired: 0,
            ),
            MethodInformations(
              customerInput: 'sender_identifier',
              customerPlaceholder: '010XXXXXXXX',
              isRequired: 1,
            ),
          ],
        ),
      ]);
      checkout.offlineMethodSelectedIndex = 99; // out of bounds
      checkout.addressIndex = 99; // out of bounds
      checkout.isLoading = true;
      checkout.notifyListeners();
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(checkout.placeOrderCalls, 0);

      // Unlock loading and tap proceed without proof -> form validation blocks submit safely (no crash, 0 placeOrder calls).
      checkout.isLoading = false;
      checkout.notifyListeners();
      await tester.pump();
      await tester.tap(find.byType(TextButton).last);
      await tester.pump();
      expect(checkout.placeOrderCalls, 0);
      expect(tester.takeException(), isNull);
    });
  });

  group('Batch 14: Credit products requests failure handling', () {
    testWidgets('CreditProductsScreen shows retry when my-requests fails instead of silent empty state',
        (tester) async {
      final dio = _FakeDioClient();
      di.sl.registerSingleton<DioClient>(dio);
      dio.onGet = (uri, _) async {
        if (uri == '/api/v1/credit-products') {
          return _ok(uri, {
            'data': [
              {'id': 12, 'name': 'Dental Chair', 'unit_price': 15000}
            ],
          });
        }
        throw DioException(requestOptions: RequestOptions(path: uri));
      };

      await tester.pumpWidget(
        ChangeNotifierProvider<AuthController>.value(
          value: _FakeAuth(loggedIn: true),
          child: _appShell(const CreditProductsScreen()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Dental Chair'), findsOneWidget);

      await tester.tap(find.text('طلباتي'));
      await tester.pumpAndSettle();
      expect(find.text('تعذر تحميل طلباتك.'), findsOneWidget);
      expect(find.text('إعادة المحاولة'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    test('ProductModel, ColorImage constructors and RefundStatus.fromJson preserve values safely', () {
      final model = ProductModel(
        totalSize: 42,
        limit: 10,
        offset: 2,
        minPrice: 15.5,
        maxPrice: 99.5,
      );
      expect(model.totalSize, 42);
      expect(model.limit, 10);
      expect(model.offset, 2);
      expect(model.minPrice, 15.5);
      expect(model.maxPrice, 99.5);

      final colorImage = ColorImage(color: 'FF0000', imageName: 'red.png');
      expect(colorImage.color, 'FF0000');
      expect(colorImage.imageName, 'red.png');

      final statusFromInt = RefundStatus.fromJson({'change_by_id': 7, 'status': 'approved'});
      final statusFromString = RefundStatus.fromJson({'change_by_id': '8', 'status': 'rejected'});
      final statusFromBad = RefundStatus.fromJson({'change_by_id': 'n/a', 'status': 'pending'});
      expect(statusFromInt.changeById, 7);
      expect(statusFromString.changeById, 8);
      expect(statusFromBad.changeById, isNull);
    });
  });
}

class _DummyContext extends Fake implements BuildContext {}
