import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_sixvalley_ecommerce/features/order/domain/models/order_model.dart';

void main() {
  for (final entry in {
    'local_purchase': 310,
    'repeated_proof': 325,
  }.entries) {
    test(
        '${entry.key} one paid checkout retains both delivered shipment histories',
        () {
      final fixture =
          File('test/fixtures/${entry.key}.json').readAsStringSync();
      final order = Orders.fromJson(jsonDecode(fixture));
      expect(order.groupOrderIds.toSet(), hasLength(2));
      expect(order.groupOrderIds, contains(order.id));
      expect(order.orderAmount, entry.value);
      expect(order.paymentStatus, 'paid');
      expect(order.orderStatus, 'delivered');
      expect(order.customerStatusLabel, 'Delivered');
      expect(order.shipmentCount, 2);
      expect(order.shipments, hasLength(order.shipmentCount));
      for (final shipment in order.shipments) {
        expect(shipment.status, order.customerStatusLabel);
        expect(shipment.steps.singleWhere((s) => s.current).label,
            shipment.status);
        expect(shipment.items.single.quantity, '1');
      }
    });
  }
}
