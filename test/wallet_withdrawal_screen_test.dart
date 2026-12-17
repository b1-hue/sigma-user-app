import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_sixvalley_ecommerce/data/datasource/remote/dio/dio_client.dart';
import 'package:flutter_sixvalley_ecommerce/di_container.dart' as di;
import 'package:flutter_sixvalley_ecommerce/features/splash/controllers/splash_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/splash/domain/models/config_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/wallet/screens/customer_withdrawal_screen.dart';
import 'package:flutter_sixvalley_ecommerce/helper/price_converter.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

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

class _FakeDioClient extends Fake implements DioClient {
  Future<Response> Function(String uri)? onGet;
  Future<Response> Function(String uri, dynamic data)? onPost;
  Future<Response> Function(String uri)? onDelete;
  final List<String> getUris = [];
  final List<Map<String, dynamic>> postRequests = [];
  final List<String> deleteUris = [];

  @override
  Future<Response> get(
    String uri, {
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    ProgressCallback? onReceiveProgress,
  }) {
    getUris.add(uri);
    return onGet!(uri);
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
  }) {
    postRequests.add({'uri': uri, 'data': data});
    return onPost!(uri, data);
  }

  @override
  Future<Response> delete(
    String uri, {
    data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) {
    deleteUris.add(uri);
    return onDelete!(uri);
  }
}

Response<dynamic> _response(String uri, Object? data, {int statusCode = 200}) {
  return Response<dynamic>(
    requestOptions: RequestOptions(path: uri),
    statusCode: statusCode,
    data: data,
  );
}

DioException _dioError(
  String uri, {
  int statusCode = 422,
  Object? data,
}) {
  final options = RequestOptions(path: uri);
  return DioException(
    requestOptions: options,
    response: Response<dynamic>(
      requestOptions: options,
      statusCode: statusCode,
      data: data,
    ),
    type: DioExceptionType.badResponse,
  );
}

String _money(num value) {
  final text = value.toDouble().toStringAsFixed(2).replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (match) => '${match[1]},');
  return PriceConverter.withSymbol(text, 'EGP', true);
}

Map<String, dynamic> _data({
  List<Map<String, dynamic>>? methods,
  List<Map<String, dynamic>>? withdrawals,
  Object? feePercent = 2,
  Object? days = 3,
  Object? balance = 1200.5,
  Map<String, dynamic>? payoutTypes,
}) {
  return {
    'balance': balance,
    'feePercent': feePercent,
    'withdrawalDays': days,
    'payoutTypes': payoutTypes ??
        {
          'mobile_wallet': 'محفظة إلكترونية',
          'instapay': 'InstaPay',
          'bank': 'حساب بنكي',
        },
    'payoutMethods': methods ??
        [
          {'id': 1, 'summary': '01012345678', 'status': 'approved'},
          {
            'id': 2,
            'summary': 'name@instapay',
            'status': 'pending',
            'review_note': null,
          },
          {
            'id': 3,
            'summary': '1234567890',
            'status': 'rejected',
            'review_note': 'رقم غلط',
          },
        ],
    'withdrawals': {
      'data': withdrawals ??
          [
            {
              'id': 9,
              'amount': 100,
              'fee_amount': 2,
              'net_amount': 98,
              'status': 'approved',
              'due_at': '2026-12-20 10:00:00',
              'reference': 'REF9',
              'admin_note': 'ملاحظة الإدارة',
            },
            {
              'id': 10,
              'amount': 50,
              'fee_amount': 1,
              'net_amount': 49,
              'status': 'pending',
              'due_at': null,
              'reference': null,
              'admin_note': null,
            },
            {
              'id': 11,
              'amount': 20,
              'fee_amount': 0.4,
              'net_amount': 19.6,
              'status': 'rejected',
              'due_at': null,
              'reference': null,
              'admin_note': null,
            },
            {
              'id': 12,
              'amount': 30,
              'fee_amount': 0.6,
              'net_amount': 29.4,
              'status': 'completed',
              'due_at': null,
              'reference': null,
              'admin_note': null,
            },
          ],
    },
  };
}

Widget _wrap() {
  return ChangeNotifierProvider<SplashController>.value(
    value: _FakeSplash(),
    child: const MaterialApp(home: CustomerWithdrawalScreen()),
  );
}

String _uuidPattern = r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$';

void _testWidgets(String description, WidgetTesterCallback callback) {
  testWidgets(description, (tester) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await callback(tester);
  });
}

void main() {
  late _FakeDioClient api;

  setUp(() {
    api = _FakeDioClient();
    di.sl.registerSingleton<DioClient>(api);
  });

  tearDown(() async {
    await di.sl.reset();
  });

  _testWidgets('loads balance, fee, methods, statuses and withdrawal requests', (tester) async {
    api.onGet = (uri) async => _response(uri, _data());

    await tester.pumpWidget(_wrap());
    await tester.pumpAndSettle();

    expect(api.getUris, ['/api/v1/customer/wallet/withdrawals']);
    expect(find.text('الرصيد المتاح للسحب ${_money(1200.5)}'), findsOneWidget);
    expect(
        find.text('رسوم السحب 2.0%، والصافي بيتحوّل لك خلال 3 يوم من اعتماد الإدارة.'),
        findsOneWidget);
    expect(find.text('رسوم السحب ${_money(0)}، وهيوصلك ${_money(0)}'), findsOneWidget);
    expect(find.text('01012345678'), findsWidgets);
    expect(find.text('name@instapay'), findsOneWidget);
    expect(find.text('1234567890'), findsOneWidget);
    expect(find.text('معتمدة'), findsOneWidget);
    expect(find.text('مرفوضة'), findsOneWidget);
    expect(find.text('الإدارة بتراجعها'), findsOneWidget);
    expect(find.text('السبب: رقم غلط'), findsOneWidget);
    expect(find.text('طلبات السحب'), findsOneWidget);
    expect(find.text('طلب #9 · معتمد — هيتحوّل في ميعاده'), findsOneWidget);
    expect(find.text('طلب #10 · بانتظار المراجعة'), findsOneWidget);
    expect(find.text('طلب #11 · مرفوض ورجع لمحفظتك'), findsOneWidget);
    expect(find.text('طلب #12 · اتحوّل'), findsOneWidget);
    expect(
      find.text([
        'المبلغ ${_money(100)} · رسوم ${_money(2)} · الصافي ${_money(98)}',
        'هيتحوّل يوم 2026-12-20',
        'رقم التحويل REF9',
        'ملاحظة الإدارة',
      ].join('\n')),
      findsOneWidget,
    );
    expect(
      find.text('المبلغ ${_money(50)} · رسوم ${_money(1)} · الصافي ${_money(49)}'),
      findsOneWidget,
    );
    expect(find.byType(MaterialBanner), findsNothing);
  });

  _testWidgets('renders empty states when no methods or withdrawals exist', (tester) async {
    api.onGet = (uri) async => _response(
          uri,
          _data(methods: const [], withdrawals: const []),
        );

    await tester.pumpWidget(_wrap());
    await tester.pumpAndSettle();

    expect(find.text('لسه ماضفتش طريقة استلام.'), findsOneWidget);
    expect(
        find.text(
            'عشان تطلب سحب، ضيف طريقة استلام (رقم محفظة أو InstaPay أو حساب بنكي) واستنى الإدارة تعتمدها.'),
        findsOneWidget);
    expect(find.text('مفيش طلبات سحب لسه.'), findsOneWidget);
  });

  _testWidgets('validates, requires acknowledgement, blocks double submit and rotates idempotency key',
      (tester) async {
    final firstPost = Completer<Response>();
    var postCalls = 0;
    api.onGet = (uri) async => _response(uri, _data());
    api.onPost = (uri, data) {
      postCalls++;
      if (postCalls == 1) return firstPost.future;
      return Future.value(_response(uri, {}));
    };

    await tester.pumpWidget(_wrap());
    await tester.pumpAndSettle();

    await tester.tap(find.byType(FilledButton));
    await tester.pump();
    expect(find.text('اكتب المبلغ'), findsOneWidget);
    expect(postCalls, 0);

    await tester.enterText(find.byType(TextFormField), '100');
    await tester.pump();
    expect(find.text('رسوم السحب ${_money(2)}، وهيوصلك ${_money(98)}'), findsOneWidget);

    await tester.tap(find.byType(FilledButton));
    await tester.pump();
    expect(find.text('وافق على حجز المبلغ وخصم رسوم السحب الأول.'), findsOneWidget);
    expect(postCalls, 0);

    await tester.tap(find.byType(Checkbox));
    await tester.pump();
    await tester.tap(find.byType(FilledButton));
    await tester.pump();

    expect(postCalls, 1);
    expect(tester.widget<FilledButton>(find.byType(FilledButton)).onPressed, isNull);
    expect(
      find.descendant(
          of: find.byType(FilledButton),
          matching: find.byType(CircularProgressIndicator)),
      findsOneWidget,
    );
    await tester.tap(find.byType(FilledButton), warnIfMissed: false);
    await tester.pump();
    expect(postCalls, 1);

    firstPost.complete(_response('/api/v1/customer/wallet/withdrawals', {}));
    await tester.pumpAndSettle();

    expect(api.postRequests, hasLength(1));
    final firstPayload = Map<String, dynamic>.from(api.postRequests.first['data'] as Map);
    expect(firstPayload['amount'], '100');
    expect(firstPayload['currency_code'], 'EGP');
    expect(firstPayload['expected_fee_percent'], 2.0);
    expect(firstPayload['acknowledge'], 1);
    expect(firstPayload['payout_method_id'], 1);
    expect(firstPayload['request_key'], matches(RegExp(_uuidPattern)));
    final firstKey = firstPayload['request_key'];
    final firstKeyString = firstKey as String;

    expect(api.getUris, hasLength(2));
    expect(find.text('تم تقديم طلب السحب للمراجعة.'), findsOneWidget);
    expect(find.text('وافق على حجز المبلغ وخصم رسوم السحب الأول.'), findsNothing);
    expect(find.text('اكتب المبلغ'), findsNothing);
    expect(tester.widget<TextFormField>(find.byType(TextFormField)).controller!.text, '');
    expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isFalse);
    expect(tester.widget<FilledButton>(find.byType(FilledButton)).onPressed, isNotNull);

    await tester.tap(find.text('تمام'));
    await tester.pump();
    expect(find.text('تم تقديم طلب السحب للمراجعة.'), findsNothing);

    await tester.enterText(find.byType(TextFormField), '50');
    await tester.pump();
    await tester.tap(find.byType(Checkbox));
    await tester.pump();
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();

    expect(api.postRequests, hasLength(2));
    final secondPayload = Map<String, dynamic>.from(api.postRequests.last['data'] as Map);
    expect(secondPayload['amount'], '50');
    expect(secondPayload['request_key'], isNot(firstKeyString));
    expect(secondPayload['request_key'], matches(RegExp(_uuidPattern)));
    expect(api.getUris, hasLength(3));
  });

  _testWidgets('shows load errors with server message or fallback and retries', (tester) async {
    var attempts = 0;
    api.onGet = (uri) async {
      attempts++;
      if (attempts == 1) {
        throw _dioError(uri, data: {
          'errors': {
            'general': ['تعذر التحميل من السيرفر']
          }
        });
      }
      return _response(uri, _data());
    };

    await tester.pumpWidget(_wrap());
    await tester.pumpAndSettle();
    expect(find.text('تعذر التحميل من السيرفر'), findsOneWidget);
    expect(find.text('سحب رصيد المحفظة'), findsOneWidget);

    await tester.tap(find.text('تعذر التحميل من السيرفر'));
    await tester.pumpAndSettle();
    expect(attempts, 2);
    expect(find.text('الرصيد المتاح للسحب ${_money(1200.5)}'), findsOneWidget);

    api.onGet = (uri) async => throw StateError('offline');
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(_wrap());
    await tester.pumpAndSettle();
    expect(find.text('تعذر تحميل بيانات السحب. اسحب لتحديث الصفحة.'), findsOneWidget);
  });

  _testWidgets('submit failure surfaces server message and fallback', (tester) async {
    api.onGet = (uri) async => _response(uri, _data());
    api.onPost = (uri, data) async =>
        throw _dioError(uri, data: {'message': 'خطأ من السيرفر'});

    await tester.pumpWidget(_wrap());
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), '100');
    await tester.tap(find.byType(Checkbox));
    await tester.pump();
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
    expect(find.text('خطأ من السيرفر'), findsOneWidget);
    expect(tester.widget<FilledButton>(find.byType(FilledButton)).onPressed, isNotNull);
    expect(find.byType(TextFormField), findsOneWidget);

    api.onPost = (uri, data) async => throw StateError('offline');
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
    expect(find.text('تعذر تقديم طلب السحب.'), findsOneWidget);
  });

  _testWidgets('removes a method after confirmation', (tester) async {
    api.onGet = (uri) async => _response(uri, _data());
    api.onDelete = (uri) async => _response(uri, {});

    await tester.pumpWidget(_wrap());
    await tester.pumpAndSettle();

    expect(find.byTooltip('مسح'), findsNWidgets(3));
    await tester.tap(find.byTooltip('مسح').first);
    await tester.pumpAndSettle();
    expect(find.text('مسح طريقة الاستلام؟'), findsOneWidget);
    expect(find.text('01012345678'), findsWidgets);
    await tester.tap(find.text('رجوع'));
    await tester.pumpAndSettle();
    expect(api.deleteUris, isEmpty);

    await tester.tap(find.byTooltip('مسح').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('مسح'));
    await tester.pumpAndSettle();
    expect(api.deleteUris, ['/api/v1/customer/wallet/payout-methods/1']);
    expect(api.getUris, hasLength(2));
    expect(find.byType(AlertDialog), findsNothing);
  });

  _testWidgets('adds a mobile wallet method and posts normalized payload', (tester) async {
    api.onGet = (uri) async => _response(uri, _data());
    api.onPost = (uri, data) async => _response(uri, {});

    await tester.pumpWidget(_wrap());
    await tester.pumpAndSettle();
    await tester.tap(find.text('إضافة طريقة استلام'));
    await tester.pumpAndSettle();

    expect(find.text('إضافة طريقة استلام'), findsOneWidget);
    expect(find.byType(TextFormField), findsNWidgets(2));
    await tester.tap(find.text('إضافة'));
    await tester.pump();
    expect(find.text('مطلوب'), findsNWidgets(2));

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'أحمد');
    await tester.enterText(fields.at(1), '01012345678');
    await tester.tap(find.text('إضافة'));
    await tester.pumpAndSettle();

    expect(api.postRequests, hasLength(1));
    expect(api.postRequests.single['uri'], '/api/v1/customer/wallet/payout-methods');
    expect(api.postRequests.single['data'], {
      'type': 'mobile_wallet',
      'holder_name': 'أحمد',
      'phone': '01012345678',
    });
    expect(find.text('اتضافت طريقة الاستلام، والإدارة هتراجعها وتعتمدها.'), findsOneWidget);
    expect(api.getUris, hasLength(2));
  });

  _testWidgets('adds bank and instapay methods and shows validation errors', (tester) async {
    api.onGet = (uri) async => _response(uri, _data());
    var postCount = 0;
    api.onPost = (uri, data) async {
      postCount++;
      if (postCount == 1) {
        throw _dioError(uri, data: {
          'errors': {
            'account_number': ['رقم الحساب مرفوض']
          }
        });
      }
      return _response(uri, {});
    };

    await tester.pumpWidget(_wrap());
    await tester.pumpAndSettle();
    await tester.tap(find.text('إضافة طريقة استلام'));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('حساب بنكي').last);
    await tester.pumpAndSettle();

    expect(find.byType(TextFormField), findsNWidgets(4));
    final bankFields = find.byType(TextFormField);
    await tester.enterText(bankFields.at(0), 'سارة');
    await tester.enterText(bankFields.at(1), 'بنك مصر');
    await tester.enterText(bankFields.at(2), '123456');
    await tester.tap(find.text('إضافة'));
    await tester.pumpAndSettle();

    expect(find.text('رقم الحساب مرفوض'), findsOneWidget);
    expect(find.byType(TextFormField), findsNWidgets(4));
    expect(tester.widget<FilledButton>(find.byType(FilledButton)).onPressed, isNotNull);

    await tester.enterText(find.byType(TextFormField).at(3), 'EG123');
    await tester.tap(find.text('إضافة'));
    await tester.pumpAndSettle();

    expect(api.postRequests, hasLength(2));
    expect(api.postRequests.last['data'], {
      'type': 'bank',
      'holder_name': 'سارة',
      'bank_name': 'بنك مصر',
      'account_number': '123456',
      'iban': 'EG123',
    });

    await tester.tap(find.text('إضافة طريقة استلام'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('InstaPay').last);
    await tester.pumpAndSettle();

    expect(find.byType(TextFormField), findsNWidgets(2));
    await tester.enterText(find.byType(TextFormField).at(0), 'محمود');
    await tester.enterText(find.byType(TextFormField).at(1), 'user@instapay');
    await tester.tap(find.text('إضافة'));
    await tester.pumpAndSettle();

    expect(api.postRequests, hasLength(3));
    expect(api.postRequests.last['data'], {
      'type': 'instapay',
      'holder_name': 'محمود',
      'address': 'user@instapay',
    });
  });
}
