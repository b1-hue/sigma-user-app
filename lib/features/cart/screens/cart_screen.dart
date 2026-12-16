import 'package:flutter_sixvalley_ecommerce/features/shipping/domain/models/shipping_method_model.dart' show ShippingMethodModel;
import 'package:flutter_sixvalley_ecommerce/features/checkout/widgets/customer_checkout_steps.dart';
import 'package:flutter/material.dart';
import 'package:flutter_sixvalley_ecommerce/theme/sigma_care_tokens.dart';
import 'package:flutter_sixvalley_ecommerce/theme/sigma_icons.dart';
import 'package:flutter_sixvalley_ecommerce/features/subscription/widgets/credit_limit_strip.dart';
import 'package:flutter_sixvalley_ecommerce/common/basewidget/sigma_responsive_content.dart';
import 'package:flutter_sixvalley_ecommerce/common/basewidget/custom_asset_image_widget.dart';
import 'package:flutter_sixvalley_ecommerce/features/cart/domain/models/cart_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/cart/widgets/circular_progress_with_logo.dart';
import 'package:flutter_sixvalley_ecommerce/features/shipping/controllers/shipping_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/splash/domain/models/config_model.dart';
import 'package:flutter_sixvalley_ecommerce/helper/cart_healper.dart';
import 'package:flutter_sixvalley_ecommerce/helper/price_converter.dart';
import 'package:flutter_sixvalley_ecommerce/helper/route_healper.dart';
import 'package:flutter_sixvalley_ecommerce/helper/shop_helper.dart';
import 'package:flutter_sixvalley_ecommerce/localization/language_constrants.dart';
import 'package:flutter_sixvalley_ecommerce/main.dart';
import 'package:flutter_sixvalley_ecommerce/features/auth/controllers/auth_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/cart/controllers/cart_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/splash/controllers/splash_controller.dart';
import 'package:flutter_sixvalley_ecommerce/theme/controllers/theme_controller.dart';
import 'package:flutter_sixvalley_ecommerce/utill/custom_themes.dart';
import 'package:flutter_sixvalley_ecommerce/utill/dimensions.dart';
import 'package:flutter_sixvalley_ecommerce/utill/images.dart';
import 'package:flutter_sixvalley_ecommerce/common/basewidget/custom_app_bar_widget.dart';
import 'package:flutter_sixvalley_ecommerce/common/basewidget/no_internet_screen_widget.dart';
import 'package:flutter_sixvalley_ecommerce/features/auth/screens/checkout_registration_screen.dart';
import 'package:flutter_sixvalley_ecommerce/common/basewidget/show_custom_snakbar_widget.dart';
import 'package:flutter_sixvalley_ecommerce/features/cart/widgets/cart_page_shimmer_widget.dart';
import 'package:flutter_sixvalley_ecommerce/features/cart/widgets/cart_widget.dart';
import 'package:flutter_sixvalley_ecommerce/features/shipping/widgets/shipping_method_bottom_sheet_widget.dart';
import 'package:just_the_tooltip/just_the_tooltip.dart';
import 'package:provider/provider.dart';

class _CartSummary {
  final List<CartModel> cartList;
  final double amount;
  final double discount;
  final double tax;
  final int totalQuantity;
  final int totalPhysical;
  final bool onlyDigital;
  final bool isItemChecked;
  final List<String?> sellerList;
  final List<CartModel> sellerGroupList;
  final List<List<CartModel>> cartProductList;
  final List<List<int>> cartProductIndexList;

  const _CartSummary({
    required this.cartList,
    required this.amount,
    required this.discount,
    required this.tax,
    required this.totalQuantity,
    required this.totalPhysical,
    required this.onlyDigital,
    required this.isItemChecked,
    required this.sellerList,
    required this.sellerGroupList,
    required this.cartProductList,
    required this.cartProductIndexList,
  });
}

class CartScreen extends StatefulWidget {
  final bool fromCheckout;
  final int sellerId;
  final bool showBackButton;
  final bool fromDashboard;
  const CartScreen(
      {super.key,
      this.fromCheckout = false,
      this.sellerId = 1,
      this.showBackButton = true,
      this.fromDashboard = false});

  @override
  CartScreenState createState() => CartScreenState();
}

class CartScreenState extends State<CartScreen> {
  bool get _showCartShippingSelector => false;
  final List<GlobalKey> sellerKeys = [];
  bool validated = false;
  bool singleVendor = false;

  Future<void> _loadData() async {
    final controller = Provider.of<CartController>(Get.context!, listen: false);
    await controller.getCartData(Get.context!);
    final uncheckedIds = controller.cartList
        .where((item) => item.isChecked != true && item.id != null)
        .map((item) => item.id!)
        .toList();
    if (uncheckedIds.isNotEmpty) {
      await controller.addRemoveCartSelectedItem(uncheckedIds, true);
    }
    controller.setCartData();
  }

  Color _currentColor = Theme.of(Get.context!).cardColor; // Initial color
  final Duration duration = const Duration(milliseconds: 500);
  void changeColor() {
    if (!mounted) return;
    setState(() {
      _currentColor = (_currentColor == Theme.of(Get.context!).cardColor)
          ? Theme.of(Get.context!).hintColor.withValues(alpha: 0.01)
          : Theme.of(Get.context!).cardColor;
      Future.delayed(const Duration(milliseconds: 700)).then((value) {
        reBackColor();
      });
      validated = true;
    });
  }

  void _scrollToSeller(int? index) async {
    if (index == null || index < 0 || index >= sellerKeys.length) return;

    final context = sellerKeys[index].currentContext;
    if (context == null) return;

    // Wait for a frame to ensure layout is ready
    await Future.delayed(const Duration(milliseconds: 100));

    if (!mounted || !context.mounted) return;
    await Scrollable.ensureVisible(
      context,
      duration: const Duration(milliseconds: 800),
      curve: Curves.easeInOutCubic,
      alignment: 0.1, // adjust if needed
    );
  }

  void reBackColor() {
    if (!mounted) return;
    setState(() {
      _currentColor = (_currentColor == Theme.of(Get.context!).cardColor)
          ? Theme.of(Get.context!).hintColor.withValues(alpha: 0.01)
          : Theme.of(Get.context!).cardColor;
    });
  }

  @override
  void initState() {
    _loadData();
    singleVendor = Provider.of<SplashController>(Get.context!, listen: false)
            .configModel
            ?.businessMode ==
        "single";
    super.initState();
  }

  final tooltipController = JustTheController();

  @override
  Widget build(BuildContext context) {
    return Consumer<SplashController>(builder: (context, configProvider, _) {
      return Consumer<ShippingController>(
          builder: (context, shippingController, _) {
        return Consumer<CartController>(builder: (context, cart, child) {
          final summary = _buildCartSummary(cart, configProvider);
          _syncSellerKeys(summary.sellerList.length);
          final requiredMinOrderQtyCart = _getRequiredMinOrderQtyCartModel(
              summary.sellerGroupList, summary.cartProductList);
          final requiredShippingCartModel = _getRequiredShippingCartModel(
              summary.sellerGroupList, summary.cartProductList);
          final requiredMinOrderAmountCart =
              _getRequiredMinOrderAmountCartModel(
                  summary.sellerGroupList, summary.cartProductList);
          return Scaffold(
            backgroundColor: Theme.of(context).scaffoldBackgroundColor,
            bottomNavigationBar: _buildCartBottomBar(
                context,
                cart,
                shippingController,
                summary,
                requiredShippingCartModel,
                requiredMinOrderQtyCart,
                requiredMinOrderAmountCart),
            appBar: CustomAppBar(
                title: getTranslated('my_cart', context),
                isBackButtonExist: widget.showBackButton),
            body: _buildCartBody(context, cart, shippingController,
                configProvider, summary, requiredShippingCartModel),
          );
        });
      });
    });
  }

  _CartSummary _buildCartSummary(
      CartController cartController, SplashController configProvider) {
    final cartList = <CartModel>[...cartController.cartList];
    bool onlyDigital = true;
    bool isItemChecked = false;
    final List<String?> sellerList = [];
    final List<CartModel> sellerGroupList = [];

    for (CartModel cart in cartList) {
      if (cart.productType == "physical" && cart.isChecked!) {
        onlyDigital = false;
      }
    }
    for (CartModel cart in cartList) {
      if (cart.isChecked! && !isItemChecked) isItemChecked = true;
      if (!sellerList.contains(cart.cartGroupId)) {
        sellerList.add(cart.cartGroupId);
        cart.isGroupChecked = false;
        sellerGroupList.add(cart);
      }
    }
    final groups = _populateCartGroups(cartList, sellerGroupList);
    final totals = _calculateCartTotals(
        cartController, cartList, groups.cartProductList, configProvider);
    return _CartSummary(
      cartList: cartList,
      amount: totals.amount,
      discount: totals.discount,
      tax: totals.tax,
      totalQuantity: totals.totalQuantity,
      totalPhysical: totals.totalPhysical,
      onlyDigital: onlyDigital,
      isItemChecked: isItemChecked,
      sellerList: sellerList,
      sellerGroupList: sellerGroupList,
      cartProductList: groups.cartProductList,
      cartProductIndexList: groups.cartProductIndexList,
    );
  }

  ({List<List<CartModel>> cartProductList, List<List<int>> cartProductIndexList})
      _populateCartGroups(
          List<CartModel> cartList, List<CartModel> sellerGroupList) {
    final List<List<CartModel>> cartProductList = [];
    final List<List<int>> cartProductIndexList = [];
    for (CartModel? seller in sellerGroupList) {
      final List<CartModel> cartLists = [];
      final List<int> indexList = [];
      bool isSellerChecked = true;
      for (CartModel cart in cartList) {
        if (seller?.cartGroupId == cart.cartGroupId) {
          cartLists.add(cart);
          indexList.add(cartList.indexOf(cart));
          if (!cart.isChecked!) {
            isSellerChecked = false;
          } else if (cart.isChecked!) {
            seller?.isGroupItemChecked = true;
          }
        }
      }
      cartProductList.add(cartLists);
      cartProductIndexList.add(indexList);
      if (isSellerChecked) seller?.isGroupChecked = true;
    }
    return (
      cartProductList: cartProductList,
      cartProductIndexList: cartProductIndexList,
    );
  }

  ({
    double amount,
    double discount,
    double tax,
    int totalQuantity,
    int totalPhysical
  }) _calculateCartTotals(CartController cartController, List<CartModel> cartList,
      List<List<CartModel>> cartProductList, SplashController configProvider) {
    double amount = 0.0;
    double discount = 0.0;
    double tax = 0.0;
    int totalQuantity = 0;
    for (int i = 0; i < cartController.cartList.length; i++) {
      final item = cartController.cartList[i];
      if (item.isChecked!) {
        totalQuantity += item.quantity!;
        amount += (item.price! - item.discount!) * item.quantity!;
        discount += item.discount! * item.quantity!;
      }
    }
    if (configProvider.configModel?.systemTaxIncludeStatus != 1) {
      tax = CartHelper().calculateVatTax(cartList);
    }
    int totalPhysical = 0;
    for (int index = 0; index < cartProductList.length; index++) {
      if (_groupHasCheckedPhysicalParts(cartProductList[index])) {
        totalPhysical += 1;
      }
    }
    return (
      amount: amount,
      discount: discount,
      tax: tax,
      totalQuantity: totalQuantity,
      totalPhysical: totalPhysical,
    );
  }

  bool _groupHasCheckedPhysicalParts(List<CartModel> items) {
    for (final item in items) {
      if (item.productType == 'physical' && item.isChecked == true) {
        return true;
      }
    }
    return false;
  }

  void _syncSellerKeys(int sellerCount) {
    if (sellerKeys.length > sellerCount) {
      sellerKeys.removeRange(sellerCount, sellerKeys.length);
    }
    while (sellerKeys.length < sellerCount) {
      sellerKeys.add(GlobalKey());
    }
  }

  Widget? _buildCartBottomBar(
    BuildContext context,
    CartController cart,
    ShippingController shippingController,
    _CartSummary summary,
    ({CartModel sellerCart, int? sellerIndex})? requiredShippingCartModel,
    ({CartModel productCart, CartModel sellerCart, int? sellerIndex})?
        requiredMinOrderQtyCart,
    ({CartModel productCart, CartModel sellerCart, int sellerIndex})?
        requiredMinOrderAmountCart,
  ) {
    if (cart.cartLoading || summary.cartList.isEmpty) return null;
    return Consumer<SplashController>(builder: (context, configProvider, _) {
      return Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        decoration: BoxDecoration(
            color: SigmaCare.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            boxShadow: [
              BoxShadow(
                  color: Colors.black.withValues(alpha: .07),
                  blurRadius: 18,
                  offset: const Offset(0, -5))
            ]),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const CreditLimitStrip(cart: true),
          _buildCartTotalRow(context, summary),
          _buildContinuePaymentRow(context, summary, requiredShippingCartModel,
              requiredMinOrderQtyCart, requiredMinOrderAmountCart),
        ]),
      );
    });
  }

  Padding _buildCartTotalRow(BuildContext context, _CartSummary summary) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(children: [
        _buildTotalPriceText(context),
        if (Provider.of<SplashController>(Get.context!, listen: false)
                    .configModel
                    ?.systemTaxIncludeStatus ==
                1)
          _buildIncVatTaxPadding(context),
        const Spacer(),
        Text(
            PriceConverter.convertPrice(
                context, summary.amount + summary.tax),
            style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: SigmaCare.primary)),
      ]),
    );
  }

  Row _buildContinuePaymentRow(
    BuildContext context,
    _CartSummary summary,
    ({CartModel sellerCart, int? sellerIndex})? requiredShippingCartModel,
    ({CartModel productCart, CartModel sellerCart, int? sellerIndex})?
        requiredMinOrderQtyCart,
    ({CartModel productCart, CartModel sellerCart, int sellerIndex})?
        requiredMinOrderAmountCart,
  ) {
    return Row(children: [
      Expanded(
        child: InkWell(
          onTap: () => _handleContinueToPaymentTap(context, summary,
              requiredShippingCartModel, requiredMinOrderQtyCart,
              requiredMinOrderAmountCart),
          child: _buildContinueToPaymentContainer(context),
        ),
      ),
    ]);
  }

  Future<void> _handleContinueToPaymentTap(
    BuildContext context,
    _CartSummary summary,
    ({CartModel sellerCart, int? sellerIndex})? requiredShippingCartModel,
    ({CartModel productCart, CartModel sellerCart, int? sellerIndex})?
        requiredMinOrderQtyCart,
    ({CartModel productCart, CartModel sellerCart, int sellerIndex})?
        requiredMinOrderAmountCart,
  ) async {
    final stockOutProduct = _hasStockOutCheckedProduct(summary);
    final closeShop = _hasClosedShopChecked(summary, context);
    if (!await validateCustomerCartLimit(context, summary.amount)) return;
    if (!context.mounted) return;
    if (!await _ensureLoggedIn(context)) return;
    if (!context.mounted) return;
    await _proceedToCheckoutAfterValidation(context, summary, stockOutProduct,
        closeShop, requiredMinOrderAmountCart, requiredMinOrderQtyCart);
  }

  bool _hasStockOutCheckedProduct(_CartSummary summary) {
    for (int index = 0; index < summary.sellerGroupList.length; index++) {
      for (CartModel cart in summary.cartProductList[index]) {
        if (cart.isChecked == true &&
            cart.quantity! > cart.productInfo!.totalCurrentStock! &&
            cart.productType == "physical") {
          return true;
        }
      }
    }
    return false;
  }

  bool _hasClosedShopChecked(_CartSummary summary, BuildContext context) {
    for (final seller in summary.sellerGroupList) {
      if (_isSellerShopClosed(seller, context) &&
          (seller.isGroupItemChecked ?? false)) {
        return true;
      }
    }
    return false;
  }

  bool _isSellerShopClosed(CartModel seller, BuildContext context) {
    if (seller.shop?.vacationEndDate == null) return false;
    final vacationIsOn = ShopHelper.isVacationActive(
      context,
      startDate: seller.shop?.vacationStartDate,
      endDate: seller.shop?.vacationEndDate,
      vacationDurationType: seller.shop?.vacationDurationType,
      vacationStatus: seller.shop?.vacationStatus,
      isInHouseSeller: seller.shop?.id == 0,
    );
    return vacationIsOn || (seller.shop?.temporaryClose ?? false);
  }

  Future<bool> _ensureLoggedIn(BuildContext context) async {
    if (!Provider.of<AuthController>(context, listen: false).isLoggedIn()) {
      final registered = await Navigator.of(context).push<bool>(
          MaterialPageRoute(builder: (_) => const CheckoutRegistrationScreen()));
      if (!context.mounted ||
          registered != true ||
          !context.read<AuthController>().isLoggedIn()) {
        return false;
      }
    }
    return true;
  }

  Future<void> _proceedToCheckoutAfterValidation(
    BuildContext context,
    _CartSummary summary,
    bool stockOutProduct,
    bool closeShop,
    ({CartModel productCart, CartModel sellerCart, int sellerIndex})?
        requiredMinOrderAmountCart,
    ({CartModel productCart, CartModel sellerCart, int? sellerIndex})?
        requiredMinOrderQtyCart,
  ) async {
    if (summary.cartList.isEmpty) {
      _showCartWarning(
          getTranslated('select_at_least_one_product', context));
    } else if (stockOutProduct) {
      _showCartWarning(
          getTranslated('stock_out_product_in_your_cart', context));
    } else if (closeShop) {
      _showCartWarning(
          getTranslated('unavailable_shop_product_in_your_cart', context));
    } else if (requiredMinOrderAmountCart != null) {
      _showCartWarning(
          '${getTranslated('minimum_order_amount', Get.context!)} '
          '${PriceConverter.convertPrice(Get.context!, requiredMinOrderAmountCart.sellerCart.minimumOrderAmountInfo)}');
      await _scrollToSellerAndHighlight(requiredMinOrderAmountCart.sellerIndex);
    } else if (!summary.isItemChecked) {
      _showCartWarning(
          getTranslated('please_select_items', context));
    } else if (requiredMinOrderQtyCart != null) {
      _showCartWarning(
          '${getTranslated('to_order', Get.context!)} '
          '${requiredMinOrderQtyCart.productCart.name} '
          '${getTranslated('min_order_quantity_is', Get.context!)} '
          '${requiredMinOrderQtyCart.productCart.productInfo?.minimumOrderQty}');
      await _scrollToSellerAndHighlight(requiredMinOrderQtyCart.sellerIndex);
    } else {
      _navigateToCheckout(summary);
    }
  }

  void _showCartWarning(String? message) {
    showCustomSnackBarWidget(message, Get.context!,
        snackBarType: SnackBarType.warning);
  }

  Future<void> _scrollToSellerAndHighlight(int? sellerIndex) async {
    _scrollToSeller(sellerIndex);
    await Future.delayed(const Duration(milliseconds: 900));
    changeColor();
  }

  void _navigateToCheckout(_CartSummary summary) {
    int sellerGroupLenght = 0;
    for (CartModel seller in summary.sellerGroupList) {
      if (seller.isGroupItemChecked == true) sellerGroupLenght += 1;
    }
    RouterHelper.getCheckoutScreenRoute(
      action: RouteAction.push,
      cartList: summary.cartList,
      fromProductDetails: false,
      totalOrderAmount: summary.amount,
      shippingFee: 0,
      discount: summary.discount,
      tax: summary.tax,
      sellerId: null,
      onlyDigital: sellerGroupLenght != summary.totalPhysical,
      hasPhysical: summary.totalPhysical > 0,
      quantity: summary.totalQuantity,
    );
  }

  Widget _buildCartBody(
    BuildContext context,
    CartController cart,
    ShippingController shippingController,
    SplashController configProvider,
    _CartSummary summary,
    ({CartModel sellerCart, int? sellerIndex})? requiredShippingCartModel,
  ) {
    return SigmaResponsiveContent(
        child: Column(children: [
      const CustomerCheckoutSteps(current: 0),
      cart.cartLoading
          ? const Expanded(child: CartPageShimmerWidget())
          : summary.sellerList.isNotEmpty
              ? _buildCartList(context, shippingController, configProvider,
                  summary, requiredShippingCartModel)
              : _buildEmptyCartExpanded(),
    ]));
  }

  Widget _buildCartList(
    BuildContext context,
    ShippingController shippingController,
    SplashController configProvider,
    _CartSummary summary,
    ({CartModel sellerCart, int? sellerIndex})? requiredShippingCartModel,
  ) {
    return Expanded(
      child: Column(children: [
        Expanded(
          child: RefreshIndicator(
            onRefresh: () async {
              await Provider.of<CartController>(context, listen: false)
                  .getCartData(context);
            },
            child: ListView(children: [
              ListView.separated(
                shrinkWrap: true,
                padding:
                    const EdgeInsets.only(bottom: Dimensions.paddingSizeSmall),
                itemCount: summary.sellerList.length,
                physics: const NeverScrollableScrollPhysics(),
                separatorBuilder: (context, index) => const SizedBox.shrink(),
                itemBuilder: (context, index) => _buildSellerCartGroup(
                    context,
                    shippingController,
                    configProvider,
                    summary,
                    requiredShippingCartModel,
                    index),
              ),
              _buildCartShippingSelector(
                  context, shippingController, configProvider, summary),
            ]),
          ),
        ),
        _buildSingleVendorFreeDeliveryFooter(context, summary),
      ]),
    );
  }

  Widget _buildCartShippingSelector(
      BuildContext context,
      ShippingController shippingController,
      SplashController configProvider,
      _CartSummary summary) {
    final showSelector = _showCartShippingSelector &&
        !summary.onlyDigital &&
        configProvider.configModel!.shippingMethod != 'sellerwise_shipping' &&
        configProvider.configModel!.inhouseSelectedShippingType == 'order_wise';
    return showSelector
        ? _buildShowModalBottomSheetInkWell(context, shippingController)
        : const SizedBox();
  }

  Widget _buildSingleVendorFreeDeliveryFooter(
      BuildContext context, _CartSummary summary) {
    final group = summary.sellerGroupList[0];
    final showFooter = group.freeDeliveryOrderAmount?.status == 1 &&
        CartHelper().hasPhysical(summary.cartProductList) &&
        group.isGroupItemChecked! &&
        singleVendor;
    return showFooter
        ? _buildSellerGroupListContainer4(context, summary.sellerGroupList)
        : const SizedBox.shrink();
  }

  Widget _buildSellerCartGroup(
    BuildContext context,
    ShippingController shippingController,
    SplashController configProvider,
    _CartSummary summary,
    ({CartModel sellerCart, int? sellerIndex})? requiredShippingCartModel,
    int index,
  ) {
    final group = summary.sellerGroupList[index];
    final totalCost = _groupCheckedTotalCost(summary.cartProductList[index]);
    final hasPhysical =
        _groupHasCheckedPhysicalParts(summary.cartProductList[index]);
    final shopClose = _isSellerShopClosed(group, context);
    final shippingState = _resolveGroupShippingState(
        context,
        summary,
        index,
        totalCost,
        shippingController,
        configProvider,
        requiredShippingCartModel);
    final borderColor = validated && shippingState.isNotValidated
        ? Theme.of(context).colorScheme.error
        : Colors.transparent;
    return AnimatedContainer(
      key: sellerKeys[index],
      duration: duration,
      decoration: BoxDecoration(
        color: shippingState.showColor ? _currentColor : Colors.transparent,
        border: Border.all(color: borderColor, width: 1),
      ),
      child: Padding(
        padding: const EdgeInsets.only(bottom: Dimensions.paddingSizeSmall),
        child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: _buildSellerGroupChildren(context, configProvider,
                summary, shippingState, index, hasPhysical, totalCost,
                shopClose, group)),
      ),
    );
  }

  List<Widget> _buildSellerGroupChildren(
    BuildContext context,
    SplashController configProvider,
    _CartSummary summary,
    ({
      ShippingMethodModel? selectedMethod,
      bool missingShipping,
      bool belowMinimum,
      bool showColor,
      bool isNotValidated
    }) shippingState,
    int index,
    bool hasPhysical,
    double totalCost,
    bool shopClose,
    CartModel group,
  ) {
    return [
      if (index == 0 && summary.cartProductList[index].isNotEmpty)
        _buildCartGroupHeader(context, summary, shopClose),
      if (shippingState.belowMinimum)
        _buildBelowMinimumSection(context, summary, configProvider,
            shippingState.selectedMethod, index, hasPhysical, totalCost),
      _buildListViewContainer(
          summary.cartProductList, index, summary.cartProductIndexList),
      if (group.freeDeliveryOrderAmount?.status == 1 &&
          hasPhysical &&
          group.isGroupItemChecked! &&
          !singleVendor)
        _buildSellerGroupListContainer2(
            context, summary.sellerGroupList, index),
    ];
  }

  double _groupCheckedTotalCost(List<CartModel> items) {
    double totalCost = 0;
    for (CartModel cart in items) {
      if (cart.isChecked ?? false) {
        totalCost += (cart.price! - cart.discount!) * cart.quantity!;
      }
    }
    return totalCost;
  }

  ({
    ShippingMethodModel? selectedMethod,
    bool missingShipping,
    bool belowMinimum,
    bool showColor,
    bool isNotValidated
  }) _resolveGroupShippingState(
    BuildContext context,
    _CartSummary summary,
    int index,
    double totalCost,
    ShippingController shippingController,
    SplashController configProvider,
    ({CartModel sellerCart, int? sellerIndex})? requiredShippingCartModel,
  ) {
    final group = summary.sellerGroupList[index];
    final belowMinimum = (group.minimumOrderAmountInfo ?? 0) > totalCost;
    final shipping = shippingController.shippingList;
    final entry =
        shipping != null && index < shipping.length ? shipping[index] : null;
    final methods = entry?.shippingMethodList;
    final selected = entry?.shippingIndex;
    final selectedMethod = methods != null &&
            selected != null &&
            selected >= 0 &&
            selected < methods.length &&
            shippingController.chosenShippingList.isNotEmpty
        ? methods[selected]
        : null;
    final missingShipping =
        configProvider.configModel!.shippingMethod == 'sellerwise_shipping' &&
            group.shippingType == 'order_wise' &&
            entry?.shippingIndex == -1 &&
            group.isGroupItemChecked == true;
    final showColor = belowMinimum ||
        (missingShipping && requiredShippingCartModel?.sellerIndex == index);
    return (
      selectedMethod: selectedMethod,
      missingShipping: missingShipping,
      belowMinimum: belowMinimum,
      showColor: showColor,
      isNotValidated: belowMinimum || missingShipping,
    );
  }

  Widget _buildCartGroupHeader(
      BuildContext context, _CartSummary summary, bool shopClose) {
    return ColoredBox(
      color: Colors.transparent,
      child: Padding(
        padding: const EdgeInsets.only(top: Dimensions.paddingSizeSmall),
        child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Column(children: [
                    Row(children: [
                      _buildShoppingBagOutlinedContainer(context),
                      Flexible(
                        child: InkWell(
                            child: _buildProductsHeaderText(context)),
                      ),
                      _buildProductCountText(context, summary),
                      if (shopClose)
                        _buildStoreIsClosedJustTheTooltip(context)
                    ]),
                  ]),
                ),
              ),
              const SizedBox(),
            ]),
      ),
    );
  }

  Text _buildProductsHeaderText(BuildContext context) {
    final darkTheme =
        Provider.of<ThemeController>(context, listen: false).darkTheme;
    return Text(
        getTranslated('products', context) ?? '',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.start,
        style: textBold.copyWith(
            fontWeight: FontWeight.w500,
            fontSize: Dimensions.fontSizeLarge,
            color: darkTheme
                ? Theme.of(context).hintColor
                : Theme.of(context).textTheme.bodyLarge?.color));
  }

  Padding _buildProductCountText(BuildContext context, _CartSummary summary) {
    final darkTheme =
        Provider.of<ThemeController>(context, listen: false).darkTheme;
    final count = summary.cartProductList
        .fold<int>(0, (sum, group) => sum + group.length);
    return Padding(
      padding: const EdgeInsets.symmetric(
          horizontal: Dimensions.paddingSizeExtraSmall),
      child: Text('($count)',
          style: textBold.copyWith(
              color: darkTheme
                  ? Theme.of(context).hintColor
                  : Theme.of(context).primaryColor,
              fontSize: Dimensions.fontSizeLarge)),
    );
  }

  Widget _buildBelowMinimumSection(
    BuildContext context,
    _CartSummary summary,
    SplashController configProvider,
    ShippingMethodModel? selectedMethod,
    int index,
    bool hasPhysical,
    double totalCost,
  ) {
    final group = summary.sellerGroupList[index];
    return Padding(
      padding: const EdgeInsets.only(
          left: Dimensions.paddingSizeDefault,
          right: Dimensions.paddingSizeDefault,
          top: Dimensions.paddingSizeSmall),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (configProvider.configModel!.shippingMethod ==
                  'sellerwise_shipping' &&
              group.shippingType == 'order_wise' &&
              hasPhysical)
            _buildShippingCostContainer(selectedMethod, context),
          if (group.minimumOrderAmountInfo! > totalCost)
            _buildMinimumOrderAmountIsPadding(
                context, summary.sellerGroupList, index),
        ],
      ),
    );
  }

  Text _buildTotalPriceText(BuildContext context) {
    return Text(
    '${getTranslated('total_price', context) ?? ''}',
    style: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: SigmaCare.muted));
  }

  Expanded _buildEmptyCartExpanded() {
    return const Expanded(
      child: NoInternetOrDataScreenWidget(
      icon: Images.emptyCart,
      icCart: true,
      isNoInternet: false,
      message: 'no_product_in_cart',
    ));
  }

  Padding _buildIncVatTaxPadding(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(
          start: 6),
      child: Text(
          '${getTranslated('inc_vat_tax', context)}',
          style: const TextStyle(
              fontSize: 12,
              color: SigmaCare.muted)),
    );
  }

  Container _buildContinueToPaymentContainer(BuildContext context) {
    return Container(
      height: 54,
      decoration: BoxDecoration(
          color: SigmaCare.primary,
          borderRadius:
              BorderRadius.circular(
                  SigmaCare.radiusCard)),
      child: Row(
          mainAxisAlignment:
              MainAxisAlignment.center,
          children: [
            Text(
                getTranslated(
                    'continue_to_payment',
                    context)!,
                style: const TextStyle(
                    fontSize: 15.5,
                    fontWeight:
                        FontWeight.w700,
                    color: Colors.white)),
            const SizedBox(width: 8),
            Icon(
                Directionality.of(
                            context) ==
                        TextDirection.rtl
                    ? SigmaIcons.arrowLeft
                    : SigmaIcons.arrowRight,
                size: 18,
                color: Colors.white),
          ]),
    );
  }

  Container _buildShoppingBagOutlinedContainer(BuildContext context) {
    return Container(
      height: 34,
      width: 34,
      margin: const EdgeInsetsDirectional.only(end: 8),
      decoration: BoxDecoration(
        color: Theme.of(context).primaryColor.withValues(alpha: .10),
        borderRadius: BorderRadius.circular(11),
      ),
      child: Icon(Icons.shopping_bag_outlined, size: 19, color: Theme.of(context).primaryColor),
    );
  }

  JustTheTooltip _buildStoreIsClosedJustTheTooltip(BuildContext context) {
    return JustTheTooltip(
      backgroundColor: Colors.black87,
      controller: tooltipController,
      preferredDirection: AxisDirection.down,
      tailLength: 10,
      tailBaseWidth: 20,
      content: Container(width: 150, padding: const EdgeInsets.all(Dimensions.paddingSizeSmall), child: Text(getTranslated('store_is_closed', context)!, style: textRegular.copyWith(color: Colors.white, fontSize: Dimensions.fontSizeDefault))),
      child: InkWell(
        onTap: () => tooltipController.showTooltip(),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeExtraSmall),
          child: SizedBox(
              width: 30,
              child: Image.asset(
                Images.warning,
                color: Theme.of(context).colorScheme.error,
              )),
        ),
      ),
    );
  }

  Container _buildShippingCostContainer(ShippingMethodModel? selectedMethod, BuildContext context) {
    return Container(
      child: selectedMethod != null
          ? Row(
              crossAxisAlignment:
                  CrossAxisAlignment
                      .start,
              children: [
                  Row(
                    children: [
                      Text(
                        '${getTranslated('shipping_cost', context) ?? ''} : ',
                        style: textRegular.copyWith(color: Theme.of(context).textTheme.bodyLarge?.color, fontSize: Dimensions.fontSizeSmall),
                      ),
                      Text(PriceConverter.convertPrice(context, selectedMethod.cost), style: textRegular.copyWith(color: Theme.of(context).textTheme.bodyLarge?.color, fontSize: Dimensions.fontSizeSmall), maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.end),
                    ],
                  ),
                  const SizedBox(
                      width: Dimensions.paddingSizeSmall),
                  Row(children: [
                    Text('${getTranslated('shipping_time', context) ?? ''} : ',
                        style: textRegular.copyWith(color: Theme.of(context).textTheme.bodyLarge?.color, fontSize: Dimensions.fontSizeSmall)),
                    Text(
                        '${selectedMethod.duration} ',
                        style: textRegular.copyWith(color: Theme.of(context).textTheme.bodyLarge?.color, fontSize: Dimensions.fontSizeSmall),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.end)
                  ]),
                ])
          : const SizedBox(),
    );
  }

  Padding _buildMinimumOrderAmountIsPadding(BuildContext context, List<CartModel> sellerGroupList, int index) {
    return Padding(
    padding: const EdgeInsets
        .symmetric(
        horizontal:
            0,
        vertical:
            0),
    child: Text(
        '${getTranslated('minimum_order_amount_is', context)} '
        '${PriceConverter.convertPrice(context, sellerGroupList[index].minimumOrderAmountInfo)}',
        style: textRegular.copyWith(
            color: Theme.of(context)
                .colorScheme
                .error,
            fontSize:
                12)));
  }

  Container _buildListViewContainer(List<List<CartModel>> cartProductList, int index, List<List<int>> cartProductIndexList) {
    return Container(
    padding: const EdgeInsets
        .only(
        bottom: 0),
    // decoration: BoxDecoration(color: Theme.of(context).cardColor),
    child: Column(
      children: [
        ListView.builder(
          physics:
              const NeverScrollableScrollPhysics(),
          shrinkWrap: true,
          padding:
              const EdgeInsets
                  .all(0),
          itemCount:
              cartProductList[
                      index]
                  .length,
          itemBuilder:
              (context, i) {
            return CartWidget(
              highLightColor:
                  _currentColor,
              cartModel:
                  cartProductList[
                      index][i],
              index:
                  cartProductIndexList[
                      index][i],
              fromCheckout: widget
                  .fromCheckout,
              isValidate:
                  validated,
            );
          },
        ),
      ],
    ));
  }

  Container _buildSellerGroupListContainer2(BuildContext context, List<CartModel> sellerGroupList, int index) {
    return Container(
      padding: const EdgeInsets
          .fromLTRB(
        Dimensions
            .paddingSizeDefault,
        0,
        Dimensions
            .paddingSizeDefault,
        0,
      ),
      child: Container(
        decoration:
            BoxDecoration(
          color:
              Theme.of(context)
                  .cardColor,
          borderRadius: BorderRadius
              .circular(Dimensions
                  .paddingSizeExtraSmall),
        ),
        child: _buildSellerGroupListContainer(context, sellerGroupList, index),
      ),
    );
  }

  Container _buildSellerGroupListContainer(BuildContext context, List<CartModel> sellerGroupList, int index) {
    return Container(
      decoration:
          BoxDecoration(
        color: Theme.of(
                context)
            .primaryColor
            .withValues(
                alpha:
                    0.03),
        borderRadius:
            BorderRadius.circular(
                Dimensions
                    .paddingSizeExtraSmall),
      ),
      child: Row(
        mainAxisAlignment:
            MainAxisAlignment
                .spaceBetween,
        children: [
          Padding(
            padding: const EdgeInsets
                .only(
                bottom: Dimensions
                    .paddingSizeSmall,
                left: Dimensions
                    .paddingSizeDefault,
                right: Dimensions
                    .paddingSizeDefault,
                top: Dimensions
                    .paddingSizeSmall),
            child: _buildAddMoreForFreeDeliveryRow(sellerGroupList, index, context),
          ),
          _buildCustomAssetImageWidgetPadding(sellerGroupList, index, context),
        ],
      ),
    );
  }

  Row _buildAddMoreForFreeDeliveryRow(List<CartModel> sellerGroupList, int index, BuildContext context) {
    return Row(
      children: [
        if (sellerGroupList[index]
                .freeDeliveryOrderAmount!
                .amountNeed! >
            0)
          Padding(
            padding: const EdgeInsets
                .symmetric(
                horizontal:
                    Dimensions.paddingSizeExtraSmall),
            child: Text(
                PriceConverter.convertPrice(context,
                    sellerGroupList[index].freeDeliveryOrderAmount!.amountNeed!),
                style: textMedium.copyWith(color: Theme.of(context).primaryColor)),
          ),
        sellerGroupList[index].freeDeliveryOrderAmount!.percentage! <
                100
            ? Text(
                '${getTranslated('add_more_for_free_delivery', context)}',
                style:
                    textMedium.copyWith(color: Theme.of(context).textTheme.titleMedium?.color))
            : Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeExtraSmall),
                child:
                    Text('${getTranslated('you_got_free_delivery', context)}', style: textBold.copyWith(color: Theme.of(context).textTheme.titleMedium?.color)),
              )
      ],
    );
  }

  Padding _buildCustomAssetImageWidgetPadding(List<CartModel> sellerGroupList, int index, BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(
          horizontal:
              Dimensions
                  .paddingSizeSmall),
      child:
          CircularProgressWithLogo(
        targetProgress:
            sellerGroupList[index]
                    .freeDeliveryOrderAmount!
                    .percentage! /
                100,
        logoAsset: CustomAssetImageWidget(
            Images
                .freeDeliveryIcon,
            color: sellerGroupList[index].freeDeliveryOrderAmount!.percentage! <
                    100
                ? Theme.of(context)
                    .colorScheme
                    .onTertiaryContainer
                : Theme.of(context)
                    .cardColor),
        progressColor: Theme.of(
                context)
            .colorScheme
            .onTertiaryContainer,
        size: 30,
        strokeWidth:
            2,
      ),
    );
  }

  InkWell _buildShowModalBottomSheetInkWell(BuildContext context, ShippingController shippingController) {
    return InkWell(
      onTap: () {
        showModalBottomSheet(
            context: context,
            isScrollControlled: true,
            backgroundColor:
                Colors.transparent,
            builder: (context) =>
                const ShippingMethodBottomSheetWidget(
                    groupId:
                        'all_cart_group',
                    sellerIndex: 0,
                    sellerId: 1));
      },
      child: Padding(
        padding: const EdgeInsets
            .fromLTRB(
            Dimensions.paddingSizeDefault,
            Dimensions.paddingSizeSmall,
            Dimensions.paddingSizeDefault,
            Dimensions
                .paddingSizeDefault),
        child: Container(
          decoration: BoxDecoration(
              border: Border.all(
                  width: 0.5,
                  color: Colors.grey),
              borderRadius:
                  const BorderRadius.all(
                      Radius.circular(
                          10))),
          child: _buildShippingControllerPadding(context, shippingController),
        ),
      ),
    );
  }

  Padding _buildShippingControllerPadding(BuildContext context, ShippingController shippingController) {
    return Padding(
      padding:
          const EdgeInsets.all(8.0),
      child: Row(
          mainAxisAlignment:
              MainAxisAlignment
                  .spaceBetween,
          children: [
            _buildChooseShippingMethodRow(context),
            SizedBox(
                height: Dimensions
                    .paddingSizeDefault),
            Row(
                mainAxisAlignment:
                    MainAxisAlignment
                        .end,
                children: [
                  _buildShippingControllerText(shippingController, context),
                  const SizedBox(
                      width: Dimensions
                          .paddingSizeExtraSmall),
                  Icon(
                      Icons
                          .keyboard_arrow_down,
                      color: Theme.of(
                              context)
                          .primaryColor),
                ]),
          ]),
    );
  }

  Row _buildChooseShippingMethodRow(BuildContext context) {
    return Row(children: [
      SizedBox(
          width: 15,
          height: 15,
          child: Image.asset(
              Images
                  .delivery,
              color: Theme.of(
                      context)
                  .textTheme
                  .bodyLarge
                  ?.color)),
      const SizedBox(
          width: Dimensions
              .paddingSizeExtraSmall),
      Text(
          getTranslated('choose_shipping_method',
              context)!,
          style: textRegular.copyWith(
              color: Theme.of(
                      context)
                  .textTheme
                  .bodyLarge
                  ?.color,
              fontSize:
                  Dimensions
                      .fontSizeSmall),
          overflow:
              TextOverflow
                  .ellipsis,
          maxLines: 1)
    ]);
  }

  Text _buildShippingControllerText(ShippingController shippingController, BuildContext context) {
    return Text(
      (shippingController
                      .shippingList ==
                  null ||
              shippingController
                  .chosenShippingList.isEmpty ||
              shippingController
                  .shippingList!
                  .isEmpty ||
              shippingController.shippingList![0].shippingMethodList ==
                  null ||
              shippingController.shippingList![0].shippingIndex ==
                  -1)
          ? ''
          : shippingController
              .shippingList![
                  0]
              .shippingMethodList![shippingController
                  .shippingList![0]
                  .shippingIndex!]
              .title
              .toString(),
      style: titilliumSemiBold.copyWith(
          color: Theme.of(
                  context)
              .hintColor),
      maxLines: 1,
      overflow:
          TextOverflow
              .ellipsis,
    );
  }

  Container _buildSellerGroupListContainer4(BuildContext context, List<CartModel> sellerGroupList) {
    return Container(
      padding: const EdgeInsets.fromLTRB(
        Dimensions.paddingSizeDefault,
        Dimensions.paddingSizeSmall,
        Dimensions.paddingSizeDefault,
        0,
      ),
      color: Theme.of(context).cardColor,
      child: _buildSellerGroupListContainer3(context, sellerGroupList),
    );
  }

  Container _buildSellerGroupListContainer3(BuildContext context, List<CartModel> sellerGroupList) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(
            Dimensions.paddingSizeExtraSmall),
      ),
      child: Container(
        decoration: BoxDecoration(
          color: Theme.of(context)
              .primaryColor
              .withValues(alpha: 0.03),
          borderRadius: BorderRadius.circular(
              Dimensions.paddingSizeExtraSmall),
        ),
        child: Row(
          mainAxisAlignment:
              MainAxisAlignment.spaceBetween,
          children: [
            Padding(
              padding: const EdgeInsets.only(
                  bottom:
                      Dimensions.paddingSizeSmall,
                  left:
                      Dimensions.paddingSizeDefault,
                  right:
                      Dimensions.paddingSizeDefault,
                  top: Dimensions.paddingSizeSmall),
              child: _buildAddMoreForFreeDeliveryRow2(sellerGroupList, context),
            ),
            _buildFreeDeliveryIconPadding(sellerGroupList, context),
          ],
        ),
      ),
    );
  }

  Row _buildAddMoreForFreeDeliveryRow2(List<CartModel> sellerGroupList, BuildContext context) {
    return Row(
      children: [
        if (sellerGroupList[0]
                .freeDeliveryOrderAmount!
                .amountNeed! >
            0)
          _buildSellerGroupListPadding(context, sellerGroupList),
        sellerGroupList[0]
                    .freeDeliveryOrderAmount!
                    .percentage! <
                100
            ? Text(
                '${getTranslated('add_more_for_free_delivery', context)}',
                style:
                    textMedium.copyWith(
                        color: Theme.of(
                                context)
                            .textTheme
                            .titleMedium
                            ?.color))
            : Padding(
                padding: const EdgeInsets
                    .symmetric(
                    horizontal: Dimensions
                        .paddingSizeExtraSmall),
                child: Text(
                    '${getTranslated('you_got_free_delivery', context)}',
                    style: textBold.copyWith(
                        color: Theme.of(
                                context)
                            .textTheme
                            .titleMedium
                            ?.color)),
              )
      ],
    );
  }

  Padding _buildSellerGroupListPadding(BuildContext context, List<CartModel> sellerGroupList) {
    return Padding(
      padding: const EdgeInsets
          .symmetric(
          horizontal: Dimensions
              .paddingSizeExtraSmall),
      child: Text(
          PriceConverter.convertPrice(
              context,
              sellerGroupList[0]
                  .freeDeliveryOrderAmount!
                  .amountNeed!),
          style: textMedium.copyWith(
              color: Theme.of(
                      context)
                  .primaryColor)),
    );
  }

  Padding _buildFreeDeliveryIconPadding(List<CartModel> sellerGroupList, BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(
          horizontal:
              Dimensions.paddingSizeSmall),
      child: CircularProgressWithLogo(
        targetProgress: sellerGroupList[0]
                .freeDeliveryOrderAmount!
                .percentage! /
            100,
        logoAsset: CustomAssetImageWidget(
            Images.freeDeliveryIcon,
            color: sellerGroupList[0]
                        .freeDeliveryOrderAmount!
                        .percentage! <
                    100
                ? Theme.of(context)
                    .colorScheme
                    .onTertiaryContainer
                : Theme.of(context)
                    .cardColor),
        progressColor: Theme.of(context)
            .colorScheme
            .onTertiaryContainer,
        size: 30,
        strokeWidth: 2,
      ),
    );
  }

  ({CartModel sellerCart, int? sellerIndex})? _getRequiredShippingCartModel(
    List<CartModel> sellerGroupList,
    List<List<CartModel>> cartProductList,
  ) {
    final ConfigModel? configModel =
        Provider.of<SplashController>(context, listen: false).configModel;
    if (configModel!.shippingMethod == 'sellerwise_shipping') {
      for (int index = 0; index < sellerGroupList.length; index++) {
        bool hasPhysical = false;
        for (CartModel cart in cartProductList[index]) {
          if (cart.productType == 'physical') {
            hasPhysical = true;
            break;
          }
        }

        if (hasPhysical &&
            sellerGroupList[index].isGroupItemChecked! &&
            sellerGroupList[index].shippingType == 'order_wise' &&
            Provider.of<ShippingController>(context, listen: false)
                    .shippingList !=
                null &&
            Provider.of<ShippingController>(context, listen: false)
                .shippingList!
                .length > index &&
            Provider.of<ShippingController>(context, listen: false)
                    .shippingList![index]
                    .shippingIndex ==
                -1 &&
            sellerGroupList[index].isGroupItemChecked!) {
          return (sellerCart: sellerGroupList[index], sellerIndex: index);
        }
      }
    }
    return null;
  }

  ({CartModel productCart, CartModel sellerCart, int? sellerIndex})?
      _getRequiredMinOrderQtyCartModel(
    List<CartModel> sellerGroupList,
    List<List<CartModel>> cartProductList,
  ) {
    for (int index = 0; index < sellerGroupList.length; index++) {
      for (CartModel cart in cartProductList[index]) {
        if (cart.isChecked == true &&
            cart.quantity! < (cart.productInfo?.minimumOrderQty ?? 1)) {
          return (
            productCart: cart,
            sellerCart: sellerGroupList[index],
            sellerIndex: index
          );
        }
      }
    }
    return null;
  }

  ({CartModel productCart, CartModel sellerCart, int sellerIndex})?
      _getRequiredMinOrderAmountCartModel(
    List<CartModel> sellerGroupList,
    List<List<CartModel>> cartProductList,
  ) {
    double total;
    for (int index = 0; index < sellerGroupList.length; index++) {
      total = 0;
      for (CartModel cart in cartProductList[index]) {
        if (cart.isChecked ?? false) {
          total += (cart.price! - cart.discount!) * cart.quantity!;
        }
      }
      if (total < (sellerGroupList[index].minimumOrderAmountInfo ?? 0)) {
        return (
          productCart: cartProductList[0][0],
          sellerCart: sellerGroupList[index],
          sellerIndex: index
        );
      }
    }
    return null;
  }

}
