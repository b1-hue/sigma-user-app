import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_sixvalley_ecommerce/data/model/api_response.dart';
import 'package:flutter_sixvalley_ecommerce/features/auth/controllers/auth_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/checkout/controllers/checkout_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/offline_payment/domain/models/offline_payment_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/order_details/controllers/order_details_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/order_details/domain/services/order_details_service_interface.dart';
import 'package:flutter_sixvalley_ecommerce/features/review/controllers/review_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/review/domain/models/review_model.dart';
import 'package:flutter_sixvalley_ecommerce/localization/app_localization.dart';
import 'package:flutter_sixvalley_ecommerce/main.dart';
import 'package:flutter_downloader/flutter_downloader.dart';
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

class _FakeOrderDetailsService implements OrderDetailsServiceInterface {
  final List<String> calls = [];
  Future<ApiResponseModel> Function(String orderId)? onGetOrderDetails;
  Future<ApiResponseModel> Function(String orderId)? onGetOrderFromOrderId;
  Future<ApiResponseModel> Function(int orderId)? onConfirmReceipt;
  Future<ApiResponseModel> Function(String orderId, String phone)? onTrackOrder;
  Future<ApiResponseModel> Function(int? orderDetailsId)? onDownloadDigital;
  Future<ApiResponseModel> Function(int? orderId)? onResendOtp;
  Future<ApiResponseModel> Function(int orderId, String otp)? onVerifyOtp;
  Future<HttpClientResponse> Function(String url)? onProductDownload;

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
  Future<ApiResponseModel> confirmReceipt(int orderId) {
    calls.add('confirm:$orderId');
    return onConfirmReceipt!(orderId);
  }

  @override
  Future<ApiResponseModel> trackOrder(String orderId, String phoneNumber) {
    calls.add('track:$orderId:$phoneNumber');
    return onTrackOrder!(orderId, phoneNumber);
  }

  @override
  Future<ApiResponseModel> downloadDigitalProduct(int orderDetailsId) {
    calls.add('download:$orderDetailsId');
    return onDownloadDigital!(orderDetailsId);
  }

  @override
  Future<ApiResponseModel> resentDigitalProductOtp(int orderId) {
    calls.add('resendOtp:$orderId');
    return onResendOtp!(orderId);
  }

  @override
  Future<ApiResponseModel> verifyDigitalProductOtp(int orderId, String otp) {
    calls.add('verifyOtp:$orderId:$otp');
    return onVerifyOtp!(orderId, otp);
  }

  @override
  Future<HttpClientResponse> productDownload(String url) {
    calls.add('productDownload:$url');
    return onProductDownload!(url);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeAuth extends Fake with ChangeNotifier implements AuthController {
  @override
  int resendTime = 0;
  bool loggedIn = true;
  @override
  bool isLoggedIn() => loggedIn;
}

class _FakeCheckout extends Fake with ChangeNotifier implements CheckoutController {
  @override
  OfflinePaymentModel? offlinePaymentModel;
  final List<String> checkedTypes = [];
  @override
  void setOfflineChecked(String type, {bool notify = true}) {
    checkedTypes.add(type);
  }
}

class _FakeReview extends Fake with ChangeNotifier implements ReviewController {
  @override
  ReviewModel? orderWiseReview;
}

class _FakeHttpClientResponse extends Fake implements HttpClientResponse {
  _FakeHttpClientResponse(this.statusCode, {List<List<int>> chunks = const []})
      : _stream = Stream<List<int>>.fromIterable(chunks);
  @override
  final int statusCode;
  final Stream<List<int>> _stream;
  @override
  StreamSubscription<List<int>> listen(
          void Function(List<int> event)? onData,
          {Function? onError,
          void Function()? onDone,
          bool? cancelOnError}) =>
      _stream.listen(onData,
          onError: onError, onDone: onDone, cancelOnError: cancelOnError);
}

Response _response(String path, dynamic data, int statusCode) => Response(
      requestOptions: RequestOptions(path: path),
      statusCode: statusCode,
      data: data,
    );

ApiResponseModel _ok([dynamic data]) =>
    ApiResponseModel.withSuccess(_response('/test', data ?? {'message': 'ok'}, 200));

ApiResponseModel _failure({int status = 500, dynamic data}) =>
    ApiResponseModel.withError(data ?? {'message': 'boom'},
        responseValue: _response('/test', data ?? {'message': 'boom'}, status));

Map<String, dynamic> _lineJson({
  int id = 7,
  int orderId = 100,
  String price = '50.50',
  String discount = '1.5',
  int qty = 2,
}) =>
    {
      'id': id,
      'order_id': orderId,
      'product_id': 1,
      'seller_id': 1,
      'qty': qty,
      'price': price,
      'tax': '0',
      'discount': discount,
      'product_details': {'id': 1, 'name': 'P', 'slug': 'p', 'product_type': 'physical'},
      'order': {'is_shipping_free': 0, 'order_status': 'processing', 'refer_and_earn_discount': 0, 'edited_status': 0},
    };

Widget _wrap(Widget home, List<SingleChildWidget> providers) {
  final app = MaterialApp(
    navigatorKey: navigatorKey,
    locale: const Locale('en'),
    supportedLocales: const [Locale('en'), Locale('ar')],
    localizationsDelegates: const [
      _TestLabelsDelegate(),
      ...GlobalMaterialLocalizations.delegates,
    ],
    home: home,
  );
  return providers.isEmpty ? app : MultiProvider(providers: providers, child: app);
}

Future<void> _mockChannels(WidgetTester tester, {
  required List<Map<String, dynamic>> enqueueCalls,
  String? enqueueResult = 'task-1',
  int permissionStatus = 1,
}) async {
  final messenger = tester.binding.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(
      const MethodChannel('flutter.baseflow.com/permissions/methods'), (call) async {
    if (call.method == 'checkPermissionStatus') return permissionStatus;
    if (call.method == 'requestPermissions') return <int, int>{};
    return null;
  });
  messenger.setMockMethodCallHandler(const MethodChannel('vn.hunghd/downloader'),
      (call) async {
    if (call.method == 'enqueue') {
      enqueueCalls.add(Map<String, dynamic>.from(call.arguments as Map));
      return enqueueResult;
    }
    return null;
  });
  messenger.setMockMethodCallHandler(const MethodChannel('open_file_manager'),
      (call) async => true);
  messenger.setMockMethodCallHandler(const MethodChannel('open_file'),
      (call) async => jsonEncode({'type': 0, 'message': 'done'}));
  addTearDown(() {
    messenger.setMockMethodCallHandler(
        const MethodChannel('flutter.baseflow.com/permissions/methods'), null);
    messenger.setMockMethodCallHandler(
        const MethodChannel('vn.hunghd/downloader'), null);
    messenger.setMockMethodCallHandler(
        const MethodChannel('open_file_manager'), null);
    messenger.setMockMethodCallHandler(const MethodChannel('open_file'), null);
  });
}

Directory? _prepareDownloadDirectory() {
  final dir = Directory('/storage/emulated/0/Download');
  if (dir.existsSync()) return null;
  Directory topmostMissing = dir;
  while (true) {
    final parent = topmostMissing.parent;
    if (parent.path == topmostMissing.path || parent.existsSync()) break;
    topmostMissing = parent;
  }
  try {
    dir.createSync(recursive: true);
  } catch (_) {
    return null;
  }
  return topmostMissing;
}

Future<void> _runProductDownload(WidgetTester tester,
    OrderDetailsController controller, void Function() start) async {
  await tester.runAsync(() async {
    start();
    for (var i = 0; i < 200 && controller.isDownloaodLoading; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    await Future<void>.delayed(const Duration(milliseconds: 60));
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('OrderDetailsController loading', () {
    test('getOrderDetails parses lines and clears stale data on failed reload', () async {
      final service = _FakeOrderDetailsService();
      final controller = OrderDetailsController(orderDetailsServiceInterface: service);
      addTearDown(controller.dispose);
      var notifications = 0;
      controller.addListener(() => notifications++);
      service.onGetOrderDetails = (id) async => _ok([_lineJson()]);

      final response = await controller.getOrderDetails('100');

      expect(response.isSuccess, isTrue);
      expect(controller.orderDetails!.single.id, 7);
      expect(controller.orderDetails!.single.price, 50.5);
      expect(controller.orderDetails!.single.qty, 2);
      expect(controller.orderDetails!.single.discount, 1.5);
      expect(notifications, 1);

      service.onGetOrderDetails = (id) async => _failure();
      await controller.getOrderDetails('100');
      expect(controller.orderDetails, isNull);
      expect(notifications, 2);
    });

    test('getOrderFromOrderId parses order and keeps previous data on failure', () async {
      final service = _FakeOrderDetailsService();
      final controller = OrderDetailsController(orderDetailsServiceInterface: service);
      addTearDown(controller.dispose);
      service.onGetOrderFromOrderId = (id) async => _ok({
            'id': 100,
            'order_amount': '135.5',
            'shipping_cost': '15',
            'order_type': 'POS',
            'is_guest': 0,
            'billing_address_data': '',
            'created_at': '2026-01-01 10:00:00',
          });

      await controller.getOrderFromOrderId('100');
      expect(controller.orders!.id, 100);
      expect(controller.orders!.orderAmount, 135.5);
      expect(controller.orders!.shippingCost, 15);
      expect(controller.orders!.orderType, 'POS');

      service.onGetOrderFromOrderId = (id) async => _failure();
      await controller.getOrderFromOrderId('100');
      expect(controller.orders!.id, 100);
    });

    test('emptyOrderDetails clears lines, order and notifies', () async {
      final service = _FakeOrderDetailsService();
      final controller = OrderDetailsController(orderDetailsServiceInterface: service);
      addTearDown(controller.dispose);
      service.onGetOrderDetails = (id) async => _ok([_lineJson()]);
      service.onGetOrderFromOrderId = (id) async => _ok({'id': 100});
      await controller.getOrderDetails('100');
      await controller.getOrderFromOrderId('100');
      var notifications = 0;
      controller.addListener(() => notifications++);

      controller.emptyOrderDetails();

      expect(controller.orderDetails, isNull);
      expect(controller.orders, isNull);
      expect(notifications, 1);
    });

    test('trackOrder marks searching while loading and parses guest lines', () async {
      final service = _FakeOrderDetailsService();
      final controller = OrderDetailsController(orderDetailsServiceInterface: service);
      addTearDown(controller.dispose);
      final completer = Completer<ApiResponseModel>();
      service.onTrackOrder = (orderId, phone) => completer.future;

      final future = controller.trackOrder(orderId: '100', phoneNumber: '01012345678');
      expect(controller.searching, isTrue);
      completer.complete(_ok([_lineJson(qty: 3)]));
      await future;

      expect(controller.searching, isFalse);
      expect(controller.orderDetails!.single.qty, 3);
      expect(service.calls, ['track:100:01012345678']);
    });

    test('trackOrder failure clears searching without throwing without a context', () async {
      final service = _FakeOrderDetailsService();
      final controller = OrderDetailsController(orderDetailsServiceInterface: service);
      addTearDown(controller.dispose);
      service.onTrackOrder = (orderId, phone) async => _failure(status: 422);

      final response = await controller.trackOrder(orderId: '100', phoneNumber: '010');

      expect(response.isSuccess, isFalse);
      expect(controller.searching, isFalse);
      expect(controller.orderDetails, isNull);
    });

    test('digital only flag notifies only when requested', () {
      final service = _FakeOrderDetailsService();
      final controller = OrderDetailsController(orderDetailsServiceInterface: service);
      addTearDown(controller.dispose);
      var notifications = 0;
      controller.addListener(() => notifications++);
      expect(controller.onlyDigital, isTrue);

      controller.digitalOnly(false);
      expect(controller.onlyDigital, isFalse);
      expect(notifications, 0);

      controller.digitalOnly(true, isUpdate: true);
      expect(controller.onlyDigital, isTrue);
      expect(notifications, 1);
    });

    test('getFileExtension keeps the dot or returns empty', () {
      final controller = OrderDetailsController(
          orderDetailsServiceInterface: _FakeOrderDetailsService());
      addTearDown(controller.dispose);
      expect(controller.getFileExtension('report.pdf'), '.pdf');
      expect(controller.getFileExtension('archive.tar.gz'), '.gz');
      expect(controller.getFileExtension('noextension'), '');
    });

    test('due payment helpers refuse a second payment in Arabic', () async {
      final controller = OrderDetailsController(
          orderDetailsServiceInterface: _FakeOrderDetailsService());
      addTearDown(controller.dispose);
      final results = await Future.wait([
        controller.duePaymentByCod(1, 'cod', null),
        controller.duePaymentByDigitalPayment(1, 'digital', null, null),
        controller.duePaymentByWallet(1, 'wallet'),
        controller.duePaymentByOfflinePayment(1, 'offline', null, null),
      ]);
      for (final result in results) {
        expect(result.error, 'لا توجد دفعة إضافية لهذا الطلب.');
        expect(result.response, isNull);
      }
    });
  });

  group('OrderDetailsController context actions', () {
    testWidgets('confirmReceipt refreshes order and lines and resets the flag',
        (tester) async {
      late BuildContext ctx;
      await tester.pumpWidget(_wrap(
          Builder(builder: (context) {
            ctx = context;
            return const Scaffold(body: SizedBox());
          }),
          const []));
      final service = _FakeOrderDetailsService();
      final controller = OrderDetailsController(orderDetailsServiceInterface: service);
      addTearDown(controller.dispose);
      service.onGetOrderFromOrderId = (id) async => _ok({'id': 100});
      service.onGetOrderDetails = (id) async => _ok([_lineJson()]);
      final completer = Completer<ApiResponseModel>();
      service.onConfirmReceipt = (id) => completer.future;

      final future = controller.confirmReceipt(100, ctx);
      expect(controller.isConfirmingReceipt, isTrue);
      completer.complete(_ok());
      await future;

      expect(controller.isConfirmingReceipt, isFalse);
      expect(service.calls, ['confirm:100', 'order:100', 'details:100']);
      expect(controller.orders!.id, 100);
      expect(controller.orderDetails!.single.id, 7);
      await tester.pump();
      expect(find.text('Receipt confirmed successfully'), findsOneWidget);

      service.onConfirmReceipt = (id) async => _failure(status: 422, data: {'message': 'Rejected'});
      final failed = await controller.confirmReceipt(100, ctx);
      expect(failed, isFalse);
      expect(controller.isConfirmingReceipt, isFalse);
      expect(service.calls, ['confirm:100', 'order:100', 'details:100', 'confirm:100']);

      service.onConfirmReceipt = (id) async => _ok({});
      service.onGetOrderFromOrderId = (id) async => throw StateError('refresh failed');
      await expectLater(controller.confirmReceipt(100, ctx), throwsStateError);
      expect(controller.isConfirmingReceipt, isFalse);
    });

    testWidgets('downloadDigitalProduct stores resend time and releases loading on errors',
        (tester) async {
      final auth = _FakeAuth();
      await tester.pumpWidget(_wrap(const Scaffold(body: SizedBox()), [
        ChangeNotifierProvider<AuthController>.value(value: auth),
      ]));
      final service = _FakeOrderDetailsService();
      final controller = OrderDetailsController(orderDetailsServiceInterface: service);
      addTearDown(controller.dispose);
      service.onDownloadDigital = (id) async => _ok({'time_count_in_second': 45});

      await controller.downloadDigitalProduct(orderDetailsId: 11);
      expect(auth.resendTime, 45);

      service.onDownloadDigital = (id) async => _failure();
      await controller.downloadDigitalProduct(orderDetailsId: 11);
      expect(controller.isLoading, isFalse);
      expect(auth.resendTime, 45);
    });

    testWidgets('verifyDigitalProductOtp failure does not pop or throw', (tester) async {
      await tester.pumpWidget(_wrap(const Scaffold(body: Text('ROUTE')), const []));
      final service = _FakeOrderDetailsService();
      final controller = OrderDetailsController(orderDetailsServiceInterface: service);
      addTearDown(controller.dispose);
      service.onVerifyOtp = (id, otp) async => _failure(status: 400);

      final response = await controller.verifyDigitalProductOtp(orderId: 5, otp: '123456');

      expect(response.isSuccess, isFalse);
      expect(controller.isLoading, isFalse);
      expect(find.text('ROUTE'), findsOneWidget);
    });

    testWidgets('setOrderReviewExpanded keeps only one line expanded and clears review data',
        (tester) async {
      final service = _FakeOrderDetailsService();
      final controller = OrderDetailsController(orderDetailsServiceInterface: service);
      addTearDown(controller.dispose);
      final review = _FakeReview()..orderWiseReview = ReviewModel();
      await tester.pumpWidget(_wrap(const Scaffold(body: SizedBox()),
          [ChangeNotifierProvider<ReviewController>.value(value: review)]));
      service.onGetOrderDetails = (id) async => _ok([_lineJson(id: 1), _lineJson(id: 2)]);
      await controller.getOrderDetails('100');
      expect(controller.orderDetails!.every((line) => line.isExpanded == false), isTrue);

      await controller.setOrderReviewExpanded(0, true);
      expect(controller.orderDetails![0].isExpanded, isTrue);
      expect(controller.orderDetails![1].isExpanded, isFalse);
      expect(review.orderWiseReview, isNull);

      await controller.setOrderReviewExpanded(1, true);
      expect(controller.orderDetails![0].isExpanded, isFalse);
      expect(controller.orderDetails![1].isExpanded, isTrue);
    });

    testWidgets('offline payment selection accepts only wallet or instapay channels',
        (tester) async {
      final controller = OrderDetailsController(
          orderDetailsServiceInterface: _FakeOrderDetailsService());
      addTearDown(controller.dispose);
      final wallets = OfflinePaymentModel(offlineMethods: [
        OfflineMethods(
          id: 3,
          methodName: 'InstaPay',
          paymentChannel: 'instapay',
          methodInformations: [
            MethodInformations(customerInput: 'sender_name'),
            MethodInformations(customerInput: 'sender_wallet_or_phone'),
          ],
        ),
        OfflineMethods(id: 4, methodName: 'COD', paymentChannel: 'cod'),
      ]);
      var notifications = 0;
      controller.addListener(() => notifications++);

      controller.setOfflinePaymentMethodSelectedIndex(0, wallets);
      expect(controller.offlineMethodSelectedIndex, 0);
      expect(controller.offlineMethodSelectedId, 3);
      expect(controller.offlineMethodSelectedName, 'InstaPay');
      expect(controller.keyList, ['sender_name', 'sender_wallet_or_phone']);
      expect(controller.inputFieldControllerList.length, 2);
      expect(notifications, 1);
      for (final field in controller.inputFieldControllerList) {
        field.dispose();
      }

      controller.setOfflinePaymentMethodSelectedIndex(1, wallets);
      controller.setOfflinePaymentMethodSelectedIndex(-1, wallets);
      controller.setOfflinePaymentMethodSelectedIndex(5, wallets);
      controller.setOfflinePaymentMethodSelectedIndex(0, null);
      expect(controller.offlineMethodSelectedIndex, 0);
      expect(controller.offlineMethodSelectedId, 3);
      expect(controller.keyList, ['sender_name', 'sender_wallet_or_phone']);
      expect(notifications, 1);

      final silent = OfflinePaymentModel(offlineMethods: [
        OfflineMethods(paymentChannel: 'wallet'),
      ]);
      controller.setOfflinePaymentMethodSelectedIndex(0, silent, notify: false);
      expect(controller.offlineMethodSelectedIndex, 0);
      expect(controller.offlineMethodSelectedId, 0);
      expect(controller.offlineMethodSelectedName, '');
      expect(controller.keyList, isEmpty);
      expect(controller.inputFieldControllerList, isEmpty);
      expect(notifications, 1);
    });

    testWidgets('setOfflineChecked and setDigitalPaymentMethodName keep flags exclusive',
        (tester) async {
      final checkout = _FakeCheckout()
        ..offlinePaymentModel = OfflinePaymentModel(offlineMethods: [
          OfflineMethods(id: 1, methodName: 'COD', paymentChannel: 'cod'),
          OfflineMethods(id: 2, methodName: 'Wallet', paymentChannel: 'wallet'),
        ]);
      final controller = OrderDetailsController(
          orderDetailsServiceInterface: _FakeOrderDetailsService());
      addTearDown(controller.dispose);
      await tester.pumpWidget(_wrap(const Scaffold(body: SizedBox()), [
        ChangeNotifierProvider<CheckoutController>.value(value: checkout),
      ]));
      var notifications = 0;
      controller.addListener(() => notifications++);

      controller.setOfflineChecked('offline');
      expect(controller.isOfflineChecked, isTrue);
      expect(controller.isCODChecked, isFalse);
      expect(controller.isWalletChecked, isFalse);
      expect(controller.paymentMethodIndex, -1);
      expect(controller.offlineMethodSelectedIndex, 1);
      expect(controller.offlineMethodSelectedId, 2);
      expect(notifications, 1);

      controller.setOfflineChecked('offline', notify: false);
      expect(controller.isOfflineChecked, isFalse);
      expect(controller.offlineMethodSelectedIndex, -1);
      expect(controller.offlineMethodSelectedId, 0);
      expect(notifications, 1);

      controller.setOfflineChecked('cod');
      expect(controller.isCODChecked, isTrue);
      expect(controller.isOfflineChecked, isFalse);
      expect(checkout.checkedTypes, ['cod']);

      controller.setOfflineChecked('wallet');
      expect(controller.isWalletChecked, isTrue);
      expect(controller.isCODChecked, isFalse);
      expect(checkout.checkedTypes, ['cod', 'wallet']);

      controller.setDigitalPaymentMethodName(4, 'Visa');
      expect(controller.paymentMethodIndex, 4);
      expect(controller.selectedDigitalPaymentMethodName, 'Visa');
      expect(controller.isCODChecked, isFalse);
      expect(controller.isWalletChecked, isFalse);
      expect(controller.isOfflineChecked, isFalse);
    });
  });

  group('OrderDetailsController.productDownload', () {
    testWidgets('non-iOS download enqueues requests and reports success', (tester) async {
      final cleanupDir = _prepareDownloadDirectory();
      if (cleanupDir != null) {
        addTearDown(() {
          if (cleanupDir.existsSync()) cleanupDir.deleteSync(recursive: true);
        });
      }
      final enqueueCalls = <Map<String, dynamic>>[];
      await _mockChannels(tester, enqueueCalls: enqueueCalls);
      if (!FlutterDownloader.initialized) {
        await tester.runAsync(() => FlutterDownloader.initialize());
      }
      await tester.pumpWidget(_wrap(const Scaffold(body: SizedBox()), const []));
      final service = _FakeOrderDetailsService();
      final controller = OrderDetailsController(orderDetailsServiceInterface: service);
      addTearDown(controller.dispose);
      final probeName = 'order_details_controller_probe_${DateTime.now().microsecondsSinceEpoch}.pdf';
      final probeFile = File('/storage/emulated/0/Download/$probeName');
      addTearDown(() {
        if (probeFile.existsSync()) probeFile.deleteSync();
      });

      await _runProductDownload(tester, controller, () {
        controller.productDownload(
            url: 'https://example.test/$probeName', fileName: probeName, index: 2);
      });
      await tester.pump();

      expect(controller.isDownloaodLoading, isFalse);
      expect(controller.downloaodIndex, 2);
      expect(enqueueCalls.single['url'], 'https://example.test/$probeName');
      expect(enqueueCalls.single['saved_dir'], '/storage/emulated/0/Download');
      expect(enqueueCalls.single['file_name'], probeName);
      expect(enqueueCalls.single['show_notification'], isTrue);
      expect(enqueueCalls.single['save_in_public_storage'], isTrue);
      expect(enqueueCalls.single['open_file_from_notification'], isTrue);
      expect(find.text('Product downloaded successfully'), findsOneWidget);
    });

    testWidgets('non-iOS unsupported extension opens the file manager and reports failure when null',
        (tester) async {
      final cleanupDir = _prepareDownloadDirectory();
      if (cleanupDir != null) {
        addTearDown(() {
          if (cleanupDir.existsSync()) cleanupDir.deleteSync(recursive: true);
        });
      }
      final enqueueCalls = <Map<String, dynamic>>[];
      await _mockChannels(tester, enqueueCalls: enqueueCalls, enqueueResult: 'task-9');
      if (!FlutterDownloader.initialized) {
        await tester.runAsync(() => FlutterDownloader.initialize());
      }
      await tester.pumpWidget(_wrap(const Scaffold(body: SizedBox()), const []));
      final service = _FakeOrderDetailsService();
      final controller = OrderDetailsController(orderDetailsServiceInterface: service);
      addTearDown(controller.dispose);
      final zipName = 'order_details_${DateTime.now().microsecondsSinceEpoch}.zip';
      final zipFile = File('/storage/emulated/0/Download/$zipName');
      addTearDown(() {
        if (zipFile.existsSync()) zipFile.deleteSync();
      });
      final managerCalls = <Map<String, dynamic>>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          const MethodChannel('open_file_manager'), (call) async {
        if (call.method == 'openFileManager') {
          managerCalls.add(Map<String, dynamic>.from(call.arguments as Map));
        }
        return true;
      });

      await _runProductDownload(tester, controller, () {
        controller.productDownload(
            url: 'https://example.test/$zipName', fileName: zipName, index: 5);
      });
      await tester.pump();
      expect(controller.downloaodIndex, 5);
      expect(controller.isDownloaodLoading, isFalse);
      expect(managerCalls.length, 1);
      expect(find.text('Product downloaded successfully'), findsOneWidget);

      ScaffoldMessenger.of(Get.context!).clearSnackBars();
      await tester.pump();

      // A null task id from the plugin is treated as a failure.
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          const MethodChannel('vn.hunghd/downloader'), (call) async => null);
      final failName = 'order_details_${DateTime.now().microsecondsSinceEpoch}_2.zip';
      final failFile = File('/storage/emulated/0/Download/$failName');
      addTearDown(() {
        if (failFile.existsSync()) failFile.deleteSync();
      });
      await _runProductDownload(tester, controller, () {
        controller.productDownload(
            url: 'https://example.test/$failName', fileName: failName, index: 6);
      });
      await tester.pump();
      expect(controller.downloaodIndex, 6);
      expect(controller.isDownloaodLoading, isFalse);
      expect(find.text('Product download failed'), findsOneWidget);
    });

    testWidgets('existing downloaded file shows the already downloaded warning', (tester) async {
      final cleanupDir = _prepareDownloadDirectory();
      if (cleanupDir != null) {
        addTearDown(() {
          if (cleanupDir.existsSync()) cleanupDir.deleteSync(recursive: true);
        });
      }
      final enqueueCalls = <Map<String, dynamic>>[];
      await _mockChannels(tester, enqueueCalls: enqueueCalls);
      await tester.pumpWidget(_wrap(const Scaffold(body: SizedBox()), const []));
      final service = _FakeOrderDetailsService();
      final controller = OrderDetailsController(orderDetailsServiceInterface: service);
      addTearDown(controller.dispose);
      final existingName = 'existing_${DateTime.now().microsecondsSinceEpoch}.pdf';
      final existingFile = File('/storage/emulated/0/Download/$existingName');
      existingFile.writeAsStringSync('ready');
      addTearDown(() {
        if (existingFile.existsSync()) existingFile.deleteSync();
      });

      await _runProductDownload(tester, controller, () {
        controller.productDownload(
            url: 'https://example.test/$existingName', fileName: existingName, index: 1);
      });
      await tester.pump();

      expect(enqueueCalls, isEmpty);
      expect(controller.isDownloaodLoading, isFalse);
      expect(find.text('File already downloaded'), findsOneWidget);
    });

    testWidgets('iOS failure branch reports failure and pops the download route', (tester) async {
      final enqueueCalls = <Map<String, dynamic>>[];
      await _mockChannels(tester, enqueueCalls: enqueueCalls);
      await tester.pumpWidget(_wrap(const Scaffold(body: SizedBox()), const []));
      navigatorKey.currentState!.push(MaterialPageRoute<void>(
          builder: (_) => const Scaffold(body: Text('DOWNLOAD_ROUTE'))));
      await tester.pumpAndSettle();
      expect(find.text('DOWNLOAD_ROUTE'), findsOneWidget);
      final service = _FakeOrderDetailsService();
      final controller = OrderDetailsController(orderDetailsServiceInterface: service);
      addTearDown(controller.dispose);
      service.onProductDownload = (url) async => _FakeHttpClientResponse(500);

      await _runProductDownload(tester, controller, () {
        controller.productDownload(
            url: 'https://example.test/fail.pdf', fileName: 'fail.pdf', index: 3, isIos: true);
      });
      await tester.pumpAndSettle();

      expect(controller.isDownloaodLoading, isFalse);
      expect(controller.downloaodIndex, 3);
      expect(service.calls, contains('productDownload:https://example.test/fail.pdf'));
      expect(enqueueCalls, isEmpty);
      expect(find.text('DOWNLOAD_ROUTE'), findsNothing);
      expect(find.text('Product download failed'), findsOneWidget);
    });

    testWidgets('productDownload disposes its temporary text controller', (tester) async {
      final enqueueCalls = <Map<String, dynamic>>[];
      await _mockChannels(tester, enqueueCalls: enqueueCalls);
      await tester.pumpWidget(_wrap(const Scaffold(body: SizedBox()), const []));
      navigatorKey.currentState!.push(MaterialPageRoute<void>(
          builder: (_) => const Scaffold(body: Text('DOWNLOAD_ROUTE'))));
      await tester.pumpAndSettle();
      final service = _FakeOrderDetailsService();
      final controller = OrderDetailsController(orderDetailsServiceInterface: service);
      addTearDown(controller.dispose);
      service.onProductDownload = (url) async => _FakeHttpClientResponse(500);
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
      await _runProductDownload(tester, controller, () {
        controller.productDownload(
            url: 'https://example.test/fail.pdf', fileName: 'fail.pdf', index: 4, isIos: true);
      });

      expect(created, isNotEmpty);
      expect(disposed.containsAll(created), isTrue);
    });

    testWidgets('iOS success branch saves the stream, opens the file and pops', (tester) async {
      final cleanupDir = _prepareDownloadDirectory();
      if (cleanupDir != null) {
        addTearDown(() {
          if (cleanupDir.existsSync()) cleanupDir.deleteSync(recursive: true);
        });
      }
      final enqueueCalls = <Map<String, dynamic>>[];
      await _mockChannels(tester, enqueueCalls: enqueueCalls);
      await tester.pumpWidget(_wrap(const Scaffold(body: SizedBox()), const []));
      navigatorKey.currentState!.push(MaterialPageRoute<void>(
          builder: (_) => const Scaffold(body: Text('DOWNLOAD_ROUTE'))));
      await tester.pumpAndSettle();
      final service = _FakeOrderDetailsService();
      final controller = OrderDetailsController(orderDetailsServiceInterface: service);
      addTearDown(controller.dispose);
      final fileName = 'ios_${DateTime.now().microsecondsSinceEpoch}.pdf';
      final savedFile = File('/storage/emulated/0/Download/$fileName');
      addTearDown(() {
        if (savedFile.existsSync()) savedFile.deleteSync();
      });
      service.onProductDownload = (url) async =>
          _FakeHttpClientResponse(200, chunks: [[1, 2, 3]]);

      await _runProductDownload(tester, controller, () {
        controller.productDownload(
            url: 'https://example.test/$fileName', fileName: fileName, index: 7, isIos: true);
      });
      await tester.pumpAndSettle();

      expect(controller.isDownloaodLoading, isFalse);
      expect(find.text('DOWNLOAD_ROUTE'), findsNothing);
      expect(find.text('Product downloaded successfully'), findsOneWidget);
      expect(savedFile.existsSync(), isTrue);
      expect(savedFile.readAsBytesSync(), [1, 2, 3]);
    });
  });
}
