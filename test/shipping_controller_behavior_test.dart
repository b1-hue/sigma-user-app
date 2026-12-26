import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_sixvalley_ecommerce/data/model/api_response.dart';
import 'package:flutter_sixvalley_ecommerce/features/cart/controllers/cart_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/cart/domain/models/cart_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/shipping/controllers/shipping_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/shipping/domain/services/shipping_service_interface.dart';
import 'package:flutter_sixvalley_ecommerce/main.dart';
import 'package:provider/provider.dart';

class _FakeShippingService implements ShippingServiceInterface {
  final List<(int?, String?)> shippingMethodCalls = [];
  final List<(int?, String?)> addArgs = [];
  final List<int> quoteArgs = [];
  final List<(int, String)> selectArgs = [];
  int chosenCalls = 0;
  int addCalls = 0;
  int quoteCalls = 0;
  int selectCalls = 0;

  Future<ApiResponseModel> Function(int? sellerId, String? type)?
      onGetShippingMethod;
  Future<ApiResponseModel> Function()? onGetChosen;
  Future<ApiResponseModel> Function()? onAdd;
  Future<ApiResponseModel> Function(int addressId)? onQuote;
  Future<ApiResponseModel> Function(int addressId, String option)? onSelect;

  @override
  Future<dynamic> getShippingMethod(int? sellerId, String? type) {
    shippingMethodCalls.add((sellerId, type));
    return onGetShippingMethod!(sellerId, type);
  }

  @override
  Future<dynamic> getChosenShippingMethod() {
    chosenCalls++;
    return onGetChosen!();
  }

  @override
  Future<dynamic> addShippingMethod(int? id, String? cartGroupId) {
    addCalls++;
    addArgs.add((id, cartGroupId));
    return onAdd!();
  }

  @override
  Future<dynamic> quoteForAddress(int addressId) {
    quoteCalls++;
    quoteArgs.add(addressId);
    return onQuote!(addressId);
  }

  @override
  Future<dynamic> selectQuoteForAddress(int addressId, String option) {
    selectCalls++;
    selectArgs.add((addressId, option));
    return onSelect!(addressId, option);
  }
}

class _FakeCartController extends Fake
    with ChangeNotifier
    implements CartController {
  int getCartDataLoadedCalls = 0;
  int getCartDataCalls = 0;

  @override
  void getCartDataLoaded() {
    getCartDataLoadedCalls++;
  }

  @override
  Future<ApiResponseModel> getCartData(BuildContext context,
      {bool reload = true}) async {
    getCartDataCalls++;
    return ApiResponseModel.withSuccess(_response('/cart', const []));
  }
}

class _CaptureContextPage extends StatelessWidget {
  const _CaptureContextPage({required this.onCapture});

  final ValueChanged<BuildContext> onCapture;

  @override
  Widget build(BuildContext context) {
    return Builder(builder: (context) {
      onCapture(context);
      return const Scaffold(body: Text('pushed-page'));
    });
  }
}

Response<dynamic> _response(String path, dynamic data, {int statusCode = 200}) {
  return Response<dynamic>(
    requestOptions: RequestOptions(path: path),
    statusCode: statusCode,
    data: data,
    headers: Headers.fromMap({
      'content-type': ['application/json'],
    }),
  );
}

ApiResponseModel _ok(String path, dynamic data) =>
    ApiResponseModel.withSuccess(_response(path, data));

ApiResponseModel _error(String path) => ApiResponseModel.withError(
    'fail', responseValue: _response(path, {'message': 'fail'}, statusCode: 500));

CartModel _cart({
  int sellerId = 5,
  String sellerIs = 'seller',
  String group = 'group-a',
}) {
  return CartModel.fromJson({
    'id': 1,
    'product_id': 10,
    'name': 'Product',
    'seller': 'Seller',
    'thumbnail': '',
    'seller_id': sellerId,
    'seller_is': sellerIs,
    'image': '',
    'price': 100,
    'quantity': 1,
    'discount': 0,
    'tax': 0,
    'cart_group_id': group,
  });
}

Map<String, dynamic> _method(int id, String title, num cost) => {
      'id': id,
      'title': title,
      'cost': cost,
      'duration': '2-3',
    };

Map<String, dynamic> _chosen({
  int id = 1,
  String group = 'group-a',
  int methodId = 2,
  num cost = 40,
}) =>
    {
      'id': id,
      'cart_group_id': group,
      'shipping_method_id': methodId,
      'shipping_cost': cost,
      'created_at': '2026-12-17T10:00:00Z',
      'updated_at': '2026-12-17T10:00:00Z',
    };

Future<BuildContext> _pumpContext(
  WidgetTester tester, {
  required CartController cart,
  GlobalKey<NavigatorState>? key,
}) async {
  late BuildContext captured;
  await tester.pumpWidget(
    ChangeNotifierProvider<CartController>.value(
      value: cart,
      child: MaterialApp(
        navigatorKey: key,
        home: Builder(builder: (context) {
          captured = context;
          return const Scaffold(body: SizedBox());
        }),
      ),
    ),
  );
  return captured;
}

void main() {
  testWidgets('getShippingMethod builds seller groups and resolves chosen index',
      (tester) async {
    final cart = _FakeCartController();
    addTearDown(cart.dispose);
    final service = _FakeShippingService()
      ..onGetChosen = (() async => _ok('/chosen', [_chosen()]))
      ..onGetShippingMethod = ((sellerId, type) async {
        if (sellerId == 5) {
          return _ok('/methods', [_method(1, 'Standard', 20), _method(2, 'Express', 40)]);
        }
        return _ok('/methods', [_method(3, 'Admin', 10)]);
      });
    final controller = ShippingController(shippingServiceInterface: service);
    addTearDown(controller.dispose);
    final context = await _pumpContext(tester, cart: cart);
    int notifications = 0;
    controller.addListener(() => notifications++);

    await controller.getShippingMethod(context, [
      [_cart(sellerId: 5, group: 'group-a')],
      [_cart(sellerId: 1, sellerIs: 'admin', group: 'group-b')],
    ]);

    expect(cart.getCartDataLoadedCalls, 1);
    expect(service.shippingMethodCalls, [(5, 'seller'), (1, 'admin')]);
    expect(controller.chosenShippingList, hasLength(1));
    expect(controller.shippingList, hasLength(2));
    expect(controller.shippingList![0].groupId, 'group-a');
    expect(controller.shippingList![0].shippingMethodList!.map((m) => m.id),
        [1, 2]);
    expect(controller.shippingList![0].shippingIndex, 1);
    expect(controller.shippingList![1].groupId, 'group-b');
    expect(controller.shippingList![1].shippingMethodList!.map((m) => m.id),
        [3]);
    expect(controller.shippingList![1].shippingIndex, -1);
    expect(controller.isLoading, isFalse);
    expect(notifications, 4);
  });

  testWidgets('getShippingMethod error keeps empty methods and notifies',
      (tester) async {
    final cart = _FakeCartController();
    addTearDown(cart.dispose);
    final service = _FakeShippingService()
      ..onGetChosen = (() async => _ok('/chosen', const []))
      ..onGetShippingMethod = ((sellerId, type) async => _error('/methods'));
    final controller = ShippingController(shippingServiceInterface: service);
    addTearDown(controller.dispose);
    final context = await _pumpContext(tester, cart: cart);
    int notifications = 0;
    controller.addListener(() => notifications++);

    await controller.getShippingMethod(context, [
      [_cart()]
    ]);

    expect(controller.shippingList, hasLength(1));
    expect(controller.shippingList![0].shippingMethodList, isEmpty);
    expect(controller.shippingList![0].shippingIndex, -1);
    expect(controller.isLoading, isFalse);
    expect(notifications, 3);
  });

  testWidgets('getAdminShippingMethodList matches chosen admin method',
      (tester) async {
    final cart = _FakeCartController();
    addTearDown(cart.dispose);
    final service = _FakeShippingService()
      ..onGetChosen = (() async => _ok('/chosen', [_chosen(methodId: 22)]))
      ..onGetShippingMethod =
          ((sellerId, type) async => _ok('/methods', [_method(21, 'A', 5), _method(22, 'B', 7)]));
    final controller = ShippingController(shippingServiceInterface: service);
    addTearDown(controller.dispose);
    final context = await _pumpContext(tester, cart: cart);
    int notifications = 0;
    controller.addListener(() => notifications++);

    await controller.getAdminShippingMethodList(context);

    expect(cart.getCartDataLoadedCalls, 1);
    expect(service.shippingMethodCalls, [(1, 'admin')]);
    expect(controller.shippingList, hasLength(1));
    expect(controller.shippingList![0].groupId, '');
    expect(controller.shippingList![0].shippingMethodList!.map((m) => m.id),
        [21, 22]);
    expect(controller.shippingList![0].shippingIndex, 1);
    expect(controller.isLoading, isFalse);
    expect(notifications, 3);

    final emptyService = _FakeShippingService()
      ..onGetChosen = (() async => _ok('/chosen', const []))
      ..onGetShippingMethod =
          ((sellerId, type) async => _ok('/methods', [_method(21, 'A', 5)]));
    final emptyController =
        ShippingController(shippingServiceInterface: emptyService);
    addTearDown(emptyController.dispose);
    await emptyController.getAdminShippingMethodList(context);
    expect(emptyController.shippingList![0].shippingIndex, -1);
  });

  testWidgets('getChosenShippingMethod parses chosen rows and keeps state on error',
      (tester) async {
    final cart = _FakeCartController();
    addTearDown(cart.dispose);
    final service = _FakeShippingService()
      ..onGetChosen = (() async => _ok('/chosen', [
            _chosen(id: 1, group: 'group-a', methodId: 2, cost: 40),
            _chosen(id: 2, group: 'group-b', methodId: 5, cost: 12.5),
          ]));
    final controller = ShippingController(shippingServiceInterface: service);
    addTearDown(controller.dispose);
    final context = await _pumpContext(tester, cart: cart);
    int notifications = 0;
    controller.addListener(() => notifications++);

    await controller.getChosenShippingMethod(context);
    expect(controller.chosenShippingList, hasLength(2));
    expect(controller.chosenShippingList[0].cartGroupId, 'group-a');
    expect(controller.chosenShippingList[0].shippingMethodId, 2);
    expect(controller.chosenShippingList[1].cartGroupId, 'group-b');
    expect(controller.chosenShippingList[1].shippingCost, 12.5);
    expect(notifications, 2);

    service.onGetChosen = (() async => _error('/chosen'));
    notifications = 0;
    await controller.getChosenShippingMethod(context);
    expect(controller.chosenShippingList, hasLength(2));
    expect(notifications, 1);
  });

  testWidgets('quoteForAddress exposes options and returns availability',
      (tester) async {
    final cart = _FakeCartController();
    addTearDown(cart.dispose);
    final service = _FakeShippingService()
      ..onQuote = ((addressId) async => _ok('/quote', {
            'options': [
              {'key': 'normal', 'shipping_cost': '25'}
            ]
          }));
    final controller = ShippingController(shippingServiceInterface: service);
    addTearDown(controller.dispose);
    final context = await _pumpContext(tester, cart: cart);
    int notifications = 0;
    controller.addListener(() => notifications++);

    expect(await controller.quoteForAddress(context, 10), isTrue);
    expect(service.quoteArgs, [10]);
    expect(controller.quotedOptions, hasLength(1));
    expect(controller.quotedOptions.first['key'], 'normal');
    expect(controller.isLoading, isFalse);
    expect(notifications, 2);

    service.onQuote =
        ((addressId) async => _ok('/quote', <String, dynamic>{}));
    notifications = 0;
    expect(await controller.quoteForAddress(context, 10), isFalse);
    expect(controller.quotedOptions, isEmpty);
    expect(notifications, 2);

    service.onQuote = ((addressId) async => _error('/quote'));
    notifications = 0;
    expect(await controller.quoteForAddress(context, 10), isFalse);
    expect(controller.isLoading, isFalse);
    expect(notifications, 2);
  });

  testWidgets('selectQuoteForAddress refreshes cart and shipping, parses cost',
      (tester) async {
    final cart = _FakeCartController();
    addTearDown(cart.dispose);
    final service = _FakeShippingService()
      ..onQuote = ((addressId) async => _ok('/quote', {
            'options': [
              {'key': 'express', 'shipping_cost': '37.5'},
              {'key': 'normal', 'shipping_cost': 15},
            ]
          }))
      ..onSelect = ((addressId, option) async => _ok('/select', {}))
      ..onGetChosen = (() async => _ok('/chosen', const []));
    final controller = ShippingController(shippingServiceInterface: service);
    addTearDown(controller.dispose);
    final context = await _pumpContext(tester, cart: cart);
    expect(await controller.quoteForAddress(context, 7), isTrue);
    int notifications = 0;
    controller.addListener(() => notifications++);

    expect(await controller.selectQuoteForAddress(context, 7, 'express'), isTrue);
    expect(service.selectArgs, [(7, 'express')]);
    expect(controller.selectedQuoteCost, 37.5);
    expect(controller.hasSelectedQuoteForAddress(7), isTrue);
    expect(controller.hasSelectedQuoteForAddress(8), isFalse);
    expect(controller.hasSelectedQuoteForAddress(null), isFalse);
    expect(cart.getCartDataCalls, 1);
    expect(service.chosenCalls, 1);
    expect(notifications, 4);
    expect(controller.isLoading, isFalse);

    service.onQuote = ((addressId) async => _ok('/quote', {
          'options': [
            {'key': 'weird', 'shipping_cost': 'abc'},
            {'key': 'free'}
          ]
        }));
    expect(await controller.quoteForAddress(context, 8), isTrue);
    expect(await controller.selectQuoteForAddress(context, 8, 'weird'), isTrue);
    expect(controller.selectedQuoteCost, 0);
    expect(controller.hasSelectedQuoteForAddress(7), isFalse);
    expect(controller.hasSelectedQuoteForAddress(8), isTrue);

    service.onQuote =
        ((addressId) async => _ok('/quote', {'options': const []}));
    expect(await controller.quoteForAddress(context, 9), isFalse);
    expect(await controller.selectQuoteForAddress(context, 9, 'missing'), isTrue);
    expect(controller.selectedQuoteCost, 0);
    expect(controller.hasSelectedQuoteForAddress(9), isTrue);

    service.onSelect = ((addressId, option) async => _error('/select'));
    notifications = 0;
    expect(await controller.selectQuoteForAddress(context, 9, 'other'), isFalse);
    expect(controller.selectedQuoteCost, 0);
    expect(controller.hasSelectedQuoteForAddress(9), isTrue);
    expect(notifications, 2);

    expect(await controller.selectQuoteForAddress(context, 10, 'other'), isFalse);
    controller.clearSelectedQuote();
    expect(controller.hasSelectedQuoteForAddress(9), isFalse);
    expect(controller.hasSelectedQuoteForAddress(10), isFalse);
    expect(controller.selectedQuoteCost, 0);
    expect(controller.quotedOptions, isEmpty);
  });

  testWidgets('shipping selection helpers update indexes and notify',
      (tester) async {
    final cart = _FakeCartController();
    addTearDown(cart.dispose);
    final controller =
        ShippingController(shippingServiceInterface: _FakeShippingService());
    addTearDown(controller.dispose);
    await _pumpContext(tester, cart: cart);
    int notifications = 0;
    controller.addListener(() => notifications++);

    expect(controller.selectedShippingType, isNull);
    expect(controller.selectedShippingTypeList, isEmpty);
    controller.initShippingMethodIndexList(2);
    expect(controller.shippingList, hasLength(2));
    expect(controller.shippingList!.every((m) => m.shippingIndex == 0), isTrue);
    expect(controller.shippingList!.every((m) => m.groupId == ''), isTrue);
    expect(notifications, 0);

    controller.setSelectedShippingMethod(1, 0);
    expect(controller.shippingList![0].shippingIndex, 1);
    expect(notifications, 1);

    controller.clearSelectedQuote();
    expect(notifications, 2);
    expect(controller.hasSelectedQuoteForAddress(1), isFalse);
  });

  testWidgets('addShippingMethod refreshes and pops with success snackbar',
      (tester) async {
    final cart = _FakeCartController();
    addTearDown(cart.dispose);
    final service = _FakeShippingService()
      ..onAdd = (() async => _ok('/add', {'message': 'ok'}))
      ..onGetChosen = (() async => _ok('/chosen', const []));
    final controller = ShippingController(shippingServiceInterface: service);
    addTearDown(controller.dispose);
    late BuildContext pageContext;
    await tester.pumpWidget(
      ChangeNotifierProvider<CartController>.value(
        value: cart,
        child: MaterialApp(
          navigatorKey: navigatorKey,
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => _CaptureContextPage(
                      onCapture: (value) => pageContext = value,
                    ),
                  ),
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('pushed-page'), findsOneWidget);

    await controller.addShippingMethod(pageContext, 22, 'group-a');
    await tester.pumpAndSettle();

    expect(service.addArgs, [(22, 'group-a')]);
    expect(cart.getCartDataCalls, 1);
    expect(service.chosenCalls, 1);
    expect(controller.isLoading, isFalse);
    expect(find.text('open'), findsOneWidget);
    expect(find.text('shipping_method_added_successfully'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
  });

  testWidgets('addShippingMethod failure pops and reports server error',
      (tester) async {
    final cart = _FakeCartController();
    addTearDown(cart.dispose);
    final service = _FakeShippingService()
      ..onAdd = (() async => _error('/add'))
      ..onGetChosen = (() async => _ok('/chosen', const []));
    final controller = ShippingController(shippingServiceInterface: service);
    addTearDown(controller.dispose);
    late BuildContext pageContext;
    await tester.pumpWidget(
      ChangeNotifierProvider<CartController>.value(
        value: cart,
        child: MaterialApp(
          navigatorKey: navigatorKey,
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => _CaptureContextPage(
                      onCapture: (value) => pageContext = value,
                    ),
                  ),
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    await controller.addShippingMethod(pageContext, 22, 'group-a');
    await tester.pumpAndSettle();

    expect(cart.getCartDataCalls, 0);
    expect(service.chosenCalls, 0);
    expect(controller.isLoading, isFalse);
    expect(find.text('open'), findsOneWidget);
    expect(find.text('internal_server_error'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
  });

  testWidgets('selectQuoteForAddress tolerates unmounted context after await',
      (tester) async {
    final cart = _FakeCartController();
    addTearDown(cart.dispose);
    final selectCompleter = Completer<ApiResponseModel>();
    final service = _FakeShippingService()
      ..onQuote = ((addressId) async => _ok('/quote', {
            'options': [
              {'key': 'normal', 'shipping_cost': '25'}
            ]
          }))
      ..onSelect = ((addressId, option) => selectCompleter.future)
      ..onGetChosen = (() async => _ok('/chosen', const []));
    final controller = ShippingController(shippingServiceInterface: service);
    addTearDown(controller.dispose);
    late BuildContext context;
    await tester.pumpWidget(
      ChangeNotifierProvider<CartController>.value(
        value: cart,
        child: MaterialApp(
          navigatorKey: navigatorKey,
          home: Builder(builder: (ctx) {
            context = ctx;
            return const Scaffold(body: SizedBox());
          }),
        ),
      ),
    );
    expect(await controller.quoteForAddress(context, 7), isTrue);

    final future = controller.selectQuoteForAddress(context, 7, 'normal');
    await tester.pump();
    await tester.pumpWidget(const SizedBox());
    selectCompleter.complete(_ok('/select', {}));
    final result = await future;

    expect(result, isTrue);
    expect(controller.hasSelectedQuoteForAddress(7), isTrue);
    expect(controller.selectedQuoteCost, 25);
    expect(cart.getCartDataCalls, 0);
    expect(service.chosenCalls, 0);
    expect(tester.takeException(), isNull);
  });
}
