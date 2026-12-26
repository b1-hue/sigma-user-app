import 'package:flutter_sixvalley_ecommerce/features/product_details/domain/models/product_details_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('constructor stores the wishList argument', () {
    expect(ProductDetailsModel(wishList: 7).wishList, 7);
    expect(ProductDetailsModel().wishList, isNull);
  });
}
