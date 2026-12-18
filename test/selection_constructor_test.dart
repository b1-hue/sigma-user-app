import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_sixvalley_ecommerce/features/brand/domain/models/brand_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/category/domain/models/category_model.dart';

void main() {
  test('catalog constructors preserve explicit and omitted selection', () {
    for (final value in [true, false, null]) {
      expect(BrandModel(checked: value).checked, value);
      expect(CategoryModel(isSelected: value).isSelected, value);
      expect(SubCategory(isSelected: value).isSelected, value);
    }
  });
}
