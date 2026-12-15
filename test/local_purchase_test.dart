import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_sixvalley_ecommerce/features/order/domain/models/order_model.dart';

void main() {
  test('one paid checkout retains both delivered shipment histories', () {
    final fixture = File('test/fixtures/local_purchase.json').readAsStringSync();
    final order = Orders.fromJson(jsonDecode(fixture));
    expect(order.groupOrderIds.toSet(), hasLength(2));
    expect(order.groupOrderIds, contains(order.id));
    expect(order.orderAmount, 310);
    expect(order.paymentStatus, 'paid');
    expect(order.orderStatus, 'delivered');
    expect(order.customerStatusLabel, 'Delivered');
    expect(order.shipmentCount, 2);
    expect(order.shipments, hasLength(order.shipmentCount));
    for (final shipment in order.shipments) {
      expect(shipment.status, order.customerStatusLabel);
      expect(shipment.steps.singleWhere((s) => s.current).label, shipment.status);
      expect(shipment.items.single.quantity, '1');
    }
  });
}
