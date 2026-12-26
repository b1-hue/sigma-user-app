import 'dart:convert';
import 'dart:io';

import 'package:flutter_sixvalley_ecommerce/features/order/domain/models/order_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // Generated with the Laravel shipment presenter and isolated SQLite orders.
  for (final language in ['ar', 'en']) {
    test('one checkout preserves both vendor shipments in $language', () {
      final file = File('test/fixtures/grouped_checkout/shipment-$language.json');
      final payload = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
      final order = Orders.fromJson(payload);
      expect(order.id, 100025);
      expect(order.orderAmount, 310);
      expect(order.groupOrderIds, [100025, 100026]);
      expect(order.shipmentCount, 2);
      expect(order.shipments, hasLength(2));
      final review = language == 'ar' ? 'قيد المراجعة' : 'Under review';
      final delivered = language == 'ar' ? 'تم التسليم' : 'Delivered';
      expect(order.customerStatusLabel, review);
      expect(order.trackingSteps.singleWhere((step) => step.current).label, review);
      expect(order.shipments.map((part) => part.status), [delivered, review]);
      for (final part in order.shipments) {
        expect(part.steps.singleWhere((step) => step.current).label, part.status);
        expect(part.items.single.name, 'Item ${part.number}');
        expect(part.items.single.quantity, part.number);
      }
    });
  }
}
