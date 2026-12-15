import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_sixvalley_ecommerce/data/model/api_response.dart';
import 'package:flutter_sixvalley_ecommerce/features/order/controllers/order_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/order/domain/models/order_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/order/domain/services/order_service_interface.dart';

class _Service implements OrderServiceInterface {
  final requests = <Completer<ApiResponseModel>>[];

  @override
  Future<ApiResponseModel> getOrderList(int offset, String status, {String? type}) {
    final next = Completer<ApiResponseModel>();
    requests.add(next);
    return next.future;
  }

  void respond(int index, int id, {int page = 1}) {
    requests[index].complete(ApiResponseModel.withSuccess(Response(
      requestOptions: RequestOptions(path: '/orders'),
      statusCode: 200,
      data: {
        'orders': [{'id': id}],
        'offset': page.toString(),
        'total_size': 2,
      },
    )));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late _Service service;
  late OrderController controller;
  setUp(() {
    service = _Service();
    controller = OrderController(orderServiceInterface: service);
    addTearDown(controller.dispose);
  });

  test('a later refresh wins when responses arrive in reverse', () async {
    final first = controller.getOrderList(1, 'ongoing');
    final second = controller.getOrderList(1, 'ongoing');
    service.respond(1, 22);
    await second;
    service.respond(0, 11);
    await first;
    expect(controller.orderModel!.orders!.single.id, 22);
  });

  test('page metadata and decimal amounts accept Laravel JSON variants', () {
    final page = OrderModel.fromJson({
      'limit': '10', 'offset': 1, 'total_size': '1',
      'orders': [{
        'id': '12', 'shipping_cost': '9.25', 'order_amount': '32.10',
        'billing_address_data': '', 'is_guest': true, 'temporary_close': 0,
      }],
    });
    expect(page.totalSize, 1);
    expect(page.limit.toString(), '10');
    expect(page.offset.toString(), '1');
    final order = page.orders!.single;
    expect(order.id, 12);
    expect(order.isGuest, 1);
    expect(order.shippingCost, 9.25);
    expect(order.orderAmount, 32.10);
    expect(order.billingAddressData, isNull);
  });

  test('overlapping pages do not repeat an order', () async {
    final first = controller.getOrderList(1, 'ongoing');
    service.respond(0, 10);
    await first;
    final next = controller.getOrderList(2, 'ongoing');
    service.respond(1, 10, page: 2);
    await next;
    expect(controller.orderModel!.orders!.single.id, 10);
    expect(controller.orderModel!.offset.toString(), '2');
  });

  test('logout invalidates in-flight account data', () async {
    final first = controller.getOrderList(1, 'ongoing');
    controller.resetOrderList();
    service.respond(0, 11);
    await first;
    expect(controller.orderModel, isNull);
  });

  test('reorder results cannot replace the order history', () async {
    final first = controller.getOrderList(1, 'ongoing');
    service.respond(0, 11);
    await first;
    final next = controller.getOrderList(1, 'delivered', type: 'reorder');
    service.respond(1, 22);
    await next;
    expect(controller.orderModel!.orders!.single.id, 11);
    expect(controller.deliveredOrderModel!.orders!.single.id, 22);
  });
}
