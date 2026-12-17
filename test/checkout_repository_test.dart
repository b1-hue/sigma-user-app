import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_sixvalley_ecommerce/data/datasource/remote/dio/dio_client.dart';
import 'package:flutter_sixvalley_ecommerce/features/auth/controllers/auth_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/auth/domain/services/auth_service_interface.dart';
import 'package:flutter_sixvalley_ecommerce/features/checkout/domain/repositories/checkout_repository.dart';
import 'package:flutter_sixvalley_ecommerce/main.dart';
import 'package:flutter_sixvalley_ecommerce/utill/app_constants.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

class _FakeAuthService implements AuthServiceInterface {
  bool loggedIn;
  String? guestToken;

  _FakeAuthService({required this.loggedIn, this.guestToken});

  @override
  bool isLoggedIn() => loggedIn;

  @override
  String? getGuestIdToken() => guestToken;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _CapturedRequest {
  final String method;
  final String uri;
  final Map<String, dynamic>? queryParameters;
  final dynamic data;

  _CapturedRequest(this.method, this.uri, {this.queryParameters, this.data});
}

class _FakeDioClient implements DioClient {
  final List<_CapturedRequest> requests = [];
  Response<dynamic>? nextResponse;
  Object? nextError;

  @override
  Future<Response> get(
    String uri, {
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    ProgressCallback? onReceiveProgress,
  }) async {
    requests.add(
      _CapturedRequest('GET', uri, queryParameters: queryParameters),
    );
    if (nextError != null) throw nextError!;
    return nextResponse ??
        Response<dynamic>(
          requestOptions: RequestOptions(path: uri),
          data: {'ok': true},
          statusCode: 200,
        );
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
    requests.add(
      _CapturedRequest(
        'POST',
        uri,
        queryParameters: queryParameters,
        data: data,
      ),
    );
    if (nextError != null) throw nextError!;
    return nextResponse ??
        Response<dynamic>(
          requestOptions: RequestOptions(path: uri),
          data: {'order_ids': [101]},
          statusCode: 200,
        );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<void> _mountAuthContext(
  WidgetTester tester, {
  required bool loggedIn,
  String? guestToken,
}) async {
  final auth = AuthController(
    authServiceInterface: _FakeAuthService(
      loggedIn: loggedIn,
      guestToken: guestToken,
    ),
  );
  addTearDown(auth.dispose);
  await tester.pumpWidget(
    ChangeNotifierProvider<AuthController>.value(
      value: auth,
      child: MaterialApp(
        navigatorKey: navigatorKey,
        home: const Scaffold(body: SizedBox.shrink()),
      ),
    ),
  );
}

void main() {
  testWidgets(
      'offlinePaymentPlaceOrder sends FormData with all fields and no file when imagePath is empty',
      (tester) async {
    await _mountAuthContext(tester, loggedIn: true, guestToken: 'guest-42');
    final client = _FakeDioClient();
    final repo = CheckoutRepository(dioClient: client);

    final result = await repo.offlinePaymentPlaceOrder(
      '10',
      '20',
      'leave at reception',
      ['method_informations'],
      ['ZW5jb2RlZA=='],
      7,
      'InstaPay',
      'ref-99',
      false,
      'secret',
      '',
    );

    expect(result.response?.statusCode, 200);
    expect(client.requests, hasLength(1));
    final req = client.requests.single;
    expect(req.method, 'POST');
    expect(req.uri, AppConstants.offlinePayment);
    expect(req.data, isA<FormData>());

    final formData = req.data as FormData;
    final fieldMap = Map<String, String>.fromEntries(formData.fields);
    expect(fieldMap, {
      'method_informations': 'ZW5jb2RlZA==',
      'method_name': 'InstaPay',
      'method_id': '7',
      'payment_note': 'ref-99',
      'address_id': '10',
      'billing_address_id': '20',
      'order_note': 'leave at reception',
      'guest_id': 'guest-42',
      'is_guest': '0',
      'is_check_create_account': '0',
      'password': 'secret',
    });
    expect(formData.files, isEmpty);
  });

  testWidgets(
      'offlinePaymentPlaceOrder handles guest defaults, empty typeValue, and attaches payment_proof file',
      (tester) async {
    await _mountAuthContext(tester, loggedIn: false, guestToken: null);
    final client = _FakeDioClient();
    final repo = CheckoutRepository(dioClient: client);

    final tempDir = Directory.systemTemp.createTempSync('sigma_proof_test_');
    final proofFile = File('${tempDir.path}/receipt.jpg')
      ..writeAsBytesSync([0xFF, 0xD8, 0xFF, 0xE0]);
    addTearDown(() {
      if (tempDir.existsSync()) {
        tempDir.deleteSync(recursive: true);
      }
    });

    final result = await tester.runAsync(() => repo.offlinePaymentPlaceOrder(
          null,
          null,
          null,
          const [],
          const [],
          12,
          'Wallet Transfer',
          null,
          true,
          null,
          proofFile.path,
        ));

    expect(result!.response?.statusCode, 200);
    final formData = client.requests.single.data as FormData;
    final fieldMap = Map<String, String>.fromEntries(formData.fields);
    expect(fieldMap, {
      'method_informations': '',
      'method_name': 'Wallet Transfer',
      'method_id': '12',
      'payment_note': '',
      'address_id': '',
      'billing_address_id': '',
      'order_note': '',
      'guest_id': '',
      'is_guest': '1',
      'is_check_create_account': '1',
      'password': '',
    });
    expect(formData.files, hasLength(1));
    expect(formData.files.single.key, 'payment_proof');
    expect(formData.files.single.value.filename, 'payment_screenshot.jpg');
    final uploadedBytes = await tester.runAsync(() => formData
        .files.single.value
        .finalize()
        .expand((chunk) => chunk)
        .toList());
    expect(uploadedBytes, [0xFF, 0xD8, 0xFF, 0xE0]);
  });

  testWidgets('offlinePaymentPlaceOrder returns ApiResponseModel error on failure',
      (tester) async {
    await _mountAuthContext(tester, loggedIn: true, guestToken: 'g-1');
    final client = _FakeDioClient()
      ..nextError = DioException(
        requestOptions: RequestOptions(path: AppConstants.offlinePayment),
        type: DioExceptionType.connectionTimeout,
      );
    final repo = CheckoutRepository(dioClient: client);

    final result = await repo.offlinePaymentPlaceOrder(
      '1',
      '1',
      '',
      const [],
      const ['abc'],
      5,
      'InstaPay',
      '',
      false,
      '',
      null,
    );

    expect(result.response, isNull);
    expect(result.error, isNotNull);
  });

  testWidgets(
      'cashOnDeliveryPlaceOrder, walletPaymentPlaceOrder, and offlinePaymentList send expected queries',
      (tester) async {
    await _mountAuthContext(tester, loggedIn: true, guestToken: 'g-77');
    final client = _FakeDioClient();
    final repo = CheckoutRepository(dioClient: client);

    await repo.cashOnDeliveryPlaceOrder(
      addressID: '3',
      billingAddressId: '4',
      orderNote: 'note',
      isCheckCreateAccount: true,
      password: 'pw',
      cashChangeAmount: 50.0,
      currentCurrencyCode: 'EGP',
    );
    await repo.walletPaymentPlaceOrder('3', '4', 'wallet note', false, '');
    await repo.offlinePaymentList();

    expect(client.requests, hasLength(3));
    expect(client.requests[0].uri, AppConstants.orderPlaceUri);
    expect(client.requests[0].queryParameters, {
      'address_id': '3',
      'billing_address_id': '4',
      'order_note': 'note',
      'guest_id': 'g-77',
      'is_guest': '0',
      'is_check_create_account': 1,
      'password': 'pw',
      'bring_change_amount': 50.0,
      'current_currency_code': 'EGP',
    });
    expect(client.requests[1].uri, AppConstants.walletPayment);
    expect(client.requests[1].queryParameters, {
      'address_id': '3',
      'billing_address_id': '4',
      'order_note': 'wallet note',
      'is_guest': 0,
    });
    expect(
      client.requests[2].uri,
      '${AppConstants.offlinePaymentList}?guest_id=g-77&is_guest=false',
    );
  });
}
