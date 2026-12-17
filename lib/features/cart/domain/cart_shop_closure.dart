import 'package:flutter/widgets.dart';
import 'package:flutter_sixvalley_ecommerce/features/cart/domain/models/cart_model.dart';
import 'package:flutter_sixvalley_ecommerce/helper/shop_helper.dart';

/// Whether a seller shop is unavailable for checkout, following Laravel's
/// independent temporary-close and vacation flags.
bool isSellerShopClosed(BuildContext context, CartModel seller) {
  if (seller.shop?.temporaryClose ?? false) return true;
  return ShopHelper.isVacationActive(
    context,
    startDate: seller.shop?.vacationStartDate,
    endDate: seller.shop?.vacationEndDate,
    vacationDurationType: seller.shop?.vacationDurationType,
    vacationStatus: seller.shop?.vacationStatus,
    isInHouseSeller: seller.shop?.id == 0,
  );
}

/// Whether any seller group with selected items is closed.
bool hasClosedSelectedSeller(
    BuildContext context, Iterable<CartModel> sellers) {
  for (final seller in sellers) {
    if ((seller.isGroupItemChecked ?? false) &&
        isSellerShopClosed(context, seller)) {
      return true;
    }
  }
  return false;
}
