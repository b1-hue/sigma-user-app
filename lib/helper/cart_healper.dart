import 'package:flutter_sixvalley_ecommerce/features/cart/domain/models/cart_model.dart';

class CartHelper {
  double calculateVatTax(List<CartModel>? cartList) {
    return (cartList ?? const <CartModel>[])
        .where((cart) => cart.isChecked == true)
        .fold(0.0, (total, cart) => total + (cart.appliedTax ?? 0));
  }

  bool hasPhysical(List<List<CartModel>> cartProductList) {
    return cartProductList.any((group) => group.any(
        (item) => item.productType == 'physical' && item.isChecked == true));
  }
}
