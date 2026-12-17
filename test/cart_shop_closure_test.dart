import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_sixvalley_ecommerce/features/cart/domain/cart_shop_closure.dart';
import 'package:flutter_sixvalley_ecommerce/features/cart/domain/models/cart_model.dart';

CartModel _seller(Map<String, dynamic> shop, {bool selected = true}) {
  final model = CartModel.fromJson({
    'product_id': 2,
    'seller_id': 3,
    'quantity': 1,
    'price': 10,
    'discount': 0,
    'tax': 0,
    'seller_is': 'seller',
    'is_checked': selected ? 1 : 0,
    'shop': {'id': 7, 'seller_id': 3, ...shop},
  });
  model.isGroupItemChecked = selected;
  return model;
}

void main() {
  testWidgets('temporary closure without vacation dates closes the shop',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: SizedBox())));
    final context = tester.element(find.byType(Scaffold));
    final closed = _seller({'temporary_close': 1});
    expect(closed.shop?.temporaryClose, isTrue);
    expect(isSellerShopClosed(context, closed), isTrue);
  });

  testWidgets('open, vacation and temporary-until-change sellers are distinct',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: SizedBox())));
    final context = tester.element(find.byType(Scaffold));
    final open = _seller({'temporary_close': 0, 'vacation_status': 0});
    expect(isSellerShopClosed(context, open), isFalse);

    final activeVacation = _seller({
      'vacation_status': 1,
      'vacation_duration_type': 'custom',
      'vacation_start_date':
          DateTime.now().subtract(const Duration(days: 1)).toIso8601String(),
      'vacation_end_date':
          DateTime.now().add(const Duration(days: 1)).toIso8601String(),
    });
    expect(isSellerShopClosed(context, activeVacation), isTrue);

    final endedVacation = _seller({
      'vacation_status': 1,
      'vacation_duration_type': 'custom',
      'vacation_start_date':
          DateTime.now().subtract(const Duration(days: 5)).toIso8601String(),
      'vacation_end_date':
          DateTime.now().subtract(const Duration(days: 1)).toIso8601String(),
    });
    expect(isSellerShopClosed(context, endedVacation), isFalse);

    final untilChange = _seller({
      'vacation_status': 1,
      'vacation_duration_type': 'until_change',
    });
    expect(isSellerShopClosed(context, untilChange), isTrue);
  });

  testWidgets('multiple sellers only block when a closed seller is selected',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: SizedBox())));
    final context = tester.element(find.byType(Scaffold));
    final closedUnselected =
        _seller({'temporary_close': 1}, selected: false);
    final openSelected = _seller({'temporary_close': 0}, selected: true);
    expect(isSellerShopClosed(context, closedUnselected), isTrue);
    expect(hasClosedSelectedSeller(context, [closedUnselected, openSelected]),
        isFalse);
    expect(hasClosedSelectedSeller(context, [openSelected]), isFalse);

    final closedSelected = _seller({'temporary_close': 1}, selected: true);
    expect(
        hasClosedSelectedSeller(
            context, [openSelected, closedSelected]),
        isTrue);
  });
}
