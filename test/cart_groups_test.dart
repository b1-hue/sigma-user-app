import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_sixvalley_ecommerce/features/cart/domain/models/cart_model.dart';
import 'package:flutter_sixvalley_ecommerce/helper/cart_healper.dart';

Map<String, dynamic> row() => {
  'product_id': 1, 'seller_id': 2, 'price': 30, 'discount': 1, 'tax': 2, 'quantity': 1,
};

CartModel item({String? productType, bool? isChecked, double? appliedTax}) =>
    CartModel.fromJson(row())
      ..productType = productType
      ..isChecked = isChecked
      ..appliedTax = appliedTax;

void main() {
  test('selected rows survive serialization and accept decimal strings', () {
    final cart = CartModel.fromJson({
      ...row(), 'price': '21.95', 'discount': '1.05', 'tax': '0.90', 'is_checked': '1',
    });
    expect(cart.price, 21.95);
    expect(cart.discount, 1.05);
    expect(cart.tax, 0.90);
    expect(cart.isChecked, isTrue);
    expect(CartModel.fromJson(cart.toJson()).isChecked, isTrue);
  });

  test('invalid prices are rejected before computing totals', () {
    expect(() => CartModel.fromJson({...row(), 'price': 'NaN'}), throwsFormatException);
  });

  final helper = CartHelper();

  test('an empty cart has no physical shipment', () {
    expect(helper.hasPhysical([]), isFalse);
  });

  test('checked physical items in later groups are included', () {
    expect(helper.hasPhysical([
      [item(productType: 'digital', isChecked: true)],
      [item(productType: 'physical', isChecked: true)],
    ]), isTrue);
  });

  test('missing selection cannot authorize shipping', () {
    expect(helper.hasPhysical([
      [item(productType: 'physical', isChecked: null)],
    ]), isFalse);
  });

  test('tax is the sum of selected server assessments only', () {
    expect(helper.calculateVatTax([
      item(appliedTax: 0.1, isChecked: true),
      item(appliedTax: 0.2, isChecked: true),
      item(appliedTax: 10, isChecked: false),
    ]), closeTo(0.3, 1e-12));
  });
}
