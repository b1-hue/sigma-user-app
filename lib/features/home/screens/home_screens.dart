import 'package:flutter/material.dart';
import 'package:flutter_sixvalley_ecommerce/features/subscription/widgets/credit_limit_strip.dart';
import 'package:flutter_sixvalley_ecommerce/common/basewidget/title_row_widget.dart';
import 'package:flutter_sixvalley_ecommerce/common/basewidget/sigma_responsive_content.dart';
import 'package:flutter_sixvalley_ecommerce/features/address/controllers/address_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/auth/controllers/auth_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/banner/controllers/banner_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/banner/widgets/banners_widget.dart';
import 'package:flutter_sixvalley_ecommerce/features/banner/widgets/footer_banner_slider_widget.dart';
import 'package:flutter_sixvalley_ecommerce/features/banner/widgets/single_banner_widget.dart';
import 'package:flutter_sixvalley_ecommerce/features/brand/controllers/brand_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/brand/widgets/brand_list_widget.dart';
import 'package:flutter_sixvalley_ecommerce/features/cart/controllers/cart_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/category/controllers/category_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/category/widgets/category_list_widget.dart';
import 'package:flutter_sixvalley_ecommerce/features/clearance_sale/widgets/clearance_sale_list_widget.dart';
import 'package:flutter_sixvalley_ecommerce/features/deal/controllers/featured_deal_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/deal/controllers/flash_deal_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/deal/widgets/featured_deal_list_widget.dart';
import 'package:flutter_sixvalley_ecommerce/features/deal/widgets/flash_deals_list_widget.dart';
import 'package:flutter_sixvalley_ecommerce/features/home/shimmers/flash_deal_shimmer.dart';
import 'package:flutter_sixvalley_ecommerce/features/home/widgets/announcement_widget.dart';
import 'package:flutter_sixvalley_ecommerce/features/home/widgets/aster_theme/find_what_you_need_shimmer.dart';
import 'package:flutter_sixvalley_ecommerce/features/home/widgets/featured_product_widget.dart';
import 'package:flutter_sixvalley_ecommerce/features/home/widgets/product_list_widget.dart';
import 'package:flutter_sixvalley_ecommerce/features/home/widgets/product_type_popup_menu_widget.dart';
import 'package:flutter_sixvalley_ecommerce/features/home/widgets/search_home_page_widget.dart';
import 'package:flutter_sixvalley_ecommerce/features/notification/controllers/notification_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/product/controllers/product_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/product/widgets/home_category_product_widget.dart';
import 'package:flutter_sixvalley_ecommerce/features/product/widgets/latest_product_list_widget.dart';
import 'package:flutter_sixvalley_ecommerce/features/product/widgets/recommended_product_widget.dart';
import 'package:flutter_sixvalley_ecommerce/features/profile/controllers/profile_contrroller.dart';
import 'package:flutter_sixvalley_ecommerce/features/splash/controllers/splash_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/splash/domain/models/config_model.dart';
import 'package:flutter_sixvalley_ecommerce/helper/route_healper.dart';
import 'package:flutter_sixvalley_ecommerce/localization/language_constrants.dart';
import 'package:flutter_sixvalley_ecommerce/main.dart';
import 'package:flutter_sixvalley_ecommerce/theme/controllers/theme_controller.dart';
import 'package:flutter_sixvalley_ecommerce/utill/custom_themes.dart';
import 'package:flutter_sixvalley_ecommerce/utill/dimensions.dart';
import 'package:flutter_sixvalley_ecommerce/utill/images.dart';
import 'package:provider/provider.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();

  static Future<void> loadData(bool reload) async {
    final context = Get.context!;
    final flashDealController =
        Provider.of<FlashDealController>(context, listen: false);
    if (flashDealController.flashDealList.isEmpty || reload) {
      // await flashDealController.getFlashDealList(reload, false);
    }
    _loadHomeSections(context, reload);
    _loadNotification(context, reload);
    await _loadSignedInProfile(context);
  }

  static void _loadHomeSections(BuildContext context, bool reload) {
    final splashController =
        Provider.of<SplashController>(context, listen: false);
    final categoryController =
        Provider.of<CategoryController>(context, listen: false);
    final bannerController =
        Provider.of<BannerController>(context, listen: false);
    final addressController =
        Provider.of<AddressController>(context, listen: false);
    final productController =
        Provider.of<ProductController>(context, listen: false);
    final brandController =
        Provider.of<BrandController>(context, listen: false);
    final featuredDealController =
        Provider.of<FeaturedDealController>(context, listen: false);
    final cartController =
        Provider.of<CartController>(context, listen: false);

    splashController.initConfig(context, null, null);
    categoryController.getCategoryList(reload);
    bannerController.getBannerList();
    addressController.getAddressList();
    cartController.getCartData(context);
    productController.getHomeCategoryProductList(reload);
    brandController.getBrandList(offset: 1, isUpdate: reload);
    featuredDealController.getFeaturedDealList();
    // productController.getLProductList('1', reload: reload);
    productController.getLatestProductList(1, isUpdate: reload);
    productController.getSelectedProductModel(1, isUpdate: reload);
    productController.getFeaturedProductModel(1, isUpdate: reload);
    productController.getRecommendedProduct();
    productController.getClearanceAllProductList(1, isUpdate: reload);
  }

  static void _loadNotification(BuildContext context, bool reload) {
    final notificationController =
        Provider.of<NotificationController>(context, listen: false);
    if (notificationController.notificationModel == null ||
        (notificationController.notificationModel != null &&
            notificationController.notificationModel!.notification!.isEmpty) ||
        reload) {
      notificationController.getNotificationList(1);
    }
  }

  static Future<void> _loadSignedInProfile(BuildContext context) async {
    final authController =
        Provider.of<AuthController>(context, listen: false);
    final profileController =
        Provider.of<ProfileController>(context, listen: false);
    if (authController.isLoggedIn() && profileController.userInfoModel == null) {
      await profileController.getUserInfo(context);
    }
  }
}

class _HomePageState extends State<HomePage> {
  final ScrollController _scrollController = ScrollController();

  void passData(int index, String title) {
    index = index;
    title = title;
  }

  @override
  Widget build(BuildContext context) {
    final ConfigModel? configModel =
        Provider.of<SplashController>(context, listen: false).configModel;

    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: SafeArea(
        child: SigmaResponsiveContent(
            child: RefreshIndicator(
          onRefresh: () async {
            await HomePage.loadData(true);
          },
          child: _buildConfigModelCustomScrollView(context, configModel),
        )),
      ),
      // ),
    );
  }

  CustomScrollView _buildConfigModelCustomScrollView(BuildContext context, ConfigModel? configModel) {
    return CustomScrollView(
      controller: _scrollController,
      slivers: [
        _buildSliverAppBar(context),
        _buildAnnouncementWidgetSliverToBoxAdapter(context),
        _buildSearchHomePageWidgetSliverPersistentHeader(),
        SliverToBoxAdapter(child: BannersWidget()),
        const SliverToBoxAdapter(child: CreditLimitStrip()),
        SliverToBoxAdapter(
          child: CategoryListWidget(isHomePage: true),
        ),
        SliverToBoxAdapter(
            child: SizedBox(height: Dimensions.paddingSizeDefault)),
        _buildSliverToBoxAdapter(),
        _buildFeaturedDealProductListSliverToBoxAdapter(),
        SliverToBoxAdapter(
          child: const ClearanceListWidget(),
        ),
        SliverToBoxAdapter(
            child: SizedBox(height: Dimensions.paddingSizeDefault)),
        _buildSingleBannersWidgetSliverToBoxAdapter(),
        SliverToBoxAdapter(
            child: SizedBox(height: Dimensions.paddingSizeDefault)),
        SliverToBoxAdapter(
          child: const FeaturedProductWidget(),
        ),
        SliverToBoxAdapter(
            child: SizedBox(height: Dimensions.paddingSizeDefault)),
        _buildRecommendedProductWidgetSliverToBoxAdapter(),
        _buildLatestProductListWidgetSliverToBoxAdapter(),
        if (configModel!.brandSetting == "1")
          _buildBrandListWidgetSliverToBoxAdapter(),
        const HomeCategoryProductWidget(isHomePage: true),
        _buildFooterBannerSliderWidgetSliverToBoxAdapter(context),
        _buildProductPopupFilterWidgetSliverPersistentHeader(context),
        HomeProductListWidget(scrollController: _scrollController),
      ],
    );
  }

  SliverToBoxAdapter _buildSliverToBoxAdapter() {
    return SliverToBoxAdapter(
      child: Column(
        children: [
          _buildHurryUpTheOfferIsLimitedGrabWhileItLastsConsumer(),
          const SizedBox(height: Dimensions.paddingSizeExtraSmall),
        ],
      ),
    );
  }

  SliverToBoxAdapter _buildRecommendedProductWidgetSliverToBoxAdapter() {
    return SliverToBoxAdapter(
      child: Padding(
          padding:
              EdgeInsets.only(bottom: Dimensions.paddingSizeDefault),
          child: RecommendedProductWidget()),
    );
  }

  SliverToBoxAdapter _buildLatestProductListWidgetSliverToBoxAdapter() {
    return SliverToBoxAdapter(
      child: Padding(
          padding:
              EdgeInsets.only(bottom: Dimensions.paddingSizeDefault),
          child: LatestProductListWidget()),
    );
  }

  SliverToBoxAdapter _buildBrandListWidgetSliverToBoxAdapter() {
    return SliverToBoxAdapter(
        child: Column(
      children: [
        const BrandListWidget(isHomePage: true),
        const SizedBox(height: Dimensions.paddingSizeDefault),
      ],
    ));
  }

  SliverAppBar _buildSliverAppBar(BuildContext context) {
    return SliverAppBar(
      floating: true,
      elevation: 0,
      toolbarHeight: 72,
      centerTitle: true,
      automaticallyImplyLeading: false,
      surfaceTintColor: Colors.transparent,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      titleSpacing: 0,
      title: const _SigmaHomeHeader(),
    );
  }

  SliverToBoxAdapter _buildAnnouncementWidgetSliverToBoxAdapter(BuildContext context) {
    return SliverToBoxAdapter(
    child: Provider.of<SplashController>(context, listen: false)
                .configModel!
                .announcement!
                .status ==
            '1'
        ? Consumer<SplashController>(
            builder: (context, announcement, _) {
            return (announcement.configModel!.announcement!
                            .announcement !=
                        null &&
                    announcement.onOff)
                ? AnnouncementWidget(
                    announcement:
                        announcement.configModel!.announcement)
                : const SizedBox();
          })
        : const SizedBox());
  }

  SliverPersistentHeader _buildSearchHomePageWidgetSliverPersistentHeader() {
    return SliverPersistentHeader(
    pinned: true,
    delegate: SliverSearchDelegate(
      child: InkWell(
        onTap: () =>
            RouterHelper.getSearchRoute(action: RouteAction.push),
        child: Material(child: SearchHomePageWidget()),
      ),
    ));
  }

  Consumer<FlashDealController> _buildHurryUpTheOfferIsLimitedGrabWhileItLastsConsumer() {
    return Consumer<FlashDealController>(
        builder: (context, megaDeal, child) {
      return megaDeal.flashDeal == null
          ? const FlashDealShimmer()
          : megaDeal.flashDealList.isNotEmpty
              ? Column(children: [
                  _buildFlashDealPadding(context, megaDeal),
                  const SizedBox(
                      height: Dimensions.paddingSizeSmall),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal:
                            Dimensions.paddingSizeDefault),
                    child: Text(
                      getTranslated(
                              'hurry_up_the_offer_is_limited_grab_while_it_lasts',
                              context) ??
                          '',
                      style: textRegular.copyWith(
                          color: Provider.of<ThemeController>(
                                      context,
                                      listen: false)
                                  .darkTheme
                              ? Theme.of(context).hintColor
                              : Theme.of(context).primaryColor,
                          fontSize: Dimensions.fontSizeDefault),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  const SizedBox(
                      height: Dimensions.paddingSizeSmall),
                  const FlashDealsListWidget()
                ])
              : const SizedBox.shrink();
    });
  }

  Padding _buildFlashDealPadding(BuildContext context, FlashDealController megaDeal) {
    return Padding(
      padding: EdgeInsets.symmetric(
          horizontal:
              Dimensions.paddingSizeDefault),
      child: FlashDealBar(
        title:
            getTranslated('flash_deal', context)!
                .toUpperCase(),
        eventDuration: megaDeal.flashDeal != null
            ? megaDeal.duration
            : null,
        onTap: () {
          RouterHelper
              .getFlashDealScreenViewRoute();
        },
      ),

      // TitleRowWidget(
      //   title: getTranslated('flash_deal', context)?.toUpperCase(),
      //   eventDuration: megaDeal.flashDeal != null ? megaDeal.duration : null,
      //   onTap: () {
      //     RouterHelper.getFlashDealScreenViewRoute();
      //   },
      //   isFlash: true,
      // ),
    );
  }

  SliverToBoxAdapter _buildFeaturedDealProductListSliverToBoxAdapter() {
    return SliverToBoxAdapter(
      child: Consumer<FeaturedDealController>(
          builder: (context, featuredDealProvider, child) {
        return featuredDealProvider.featuredDealProductList != null
            ? featuredDealProvider.featuredDealProductList!.isNotEmpty
                ? _buildFeaturedDealsColumn(context)
                : const SizedBox.shrink()
            : const FindWhatYouNeedShimmer();
      }),
    );
  }

  Column _buildFeaturedDealsColumn(BuildContext context) {
    return Column(
      children: [
        Stack(children: [
          Container(
            width: MediaQuery.of(context).size.width,
            height: 150,
            color: Provider.of<ThemeController>(context,
                        listen: false)
                    .darkTheme
                ? Theme.of(context).highlightColor
                : Theme.of(context)
                    .colorScheme
                    .onTertiary,
          ),
          Column(children: [
            Padding(
              padding: const EdgeInsets.symmetric(
                  vertical:
                      Dimensions.paddingSizeDefault),
              child: TitleRowWidget(
                title:
                    '${getTranslated('featured_deals', context)}',
                onTap: () {
                  RouterHelper
                      .getFeaturedDealScreenViewRoute();
                },
              ),
            ),
            const FeaturedDealsListWidget(),
          ]),
        ]),
        const SizedBox(
            height: Dimensions.paddingSizeDefault),
      ],
    );
  }

  SliverToBoxAdapter _buildSingleBannersWidgetSliverToBoxAdapter() {
    return SliverToBoxAdapter(
      child: Consumer<BannerController>(
          builder: (context, footerBannerProvider, child) {
        return footerBannerProvider.footerBannerList != null &&
                footerBannerProvider.footerBannerList!.isNotEmpty
            ? Padding(
                padding: const EdgeInsets.symmetric(
                    horizontal: Dimensions.paddingSizeDefault),
                child: SingleBannersWidget(
                    bannerModel:
                        footerBannerProvider.footerBannerList?[0]))
            : const SizedBox();
      }),
    );
  }

  SliverToBoxAdapter _buildFooterBannerSliderWidgetSliverToBoxAdapter(BuildContext context) {
    return SliverToBoxAdapter(
      child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if ((Provider.of<BannerController>(context, listen: false)
                        .footerBannerList
                        ?.length ??
                    0) >
                1)
              const SizedBox(height: Dimensions.paddingSizeDefault),
            const FooterBannerSliderWidget(),
          ]),
    );
  }

  SliverPersistentHeader _buildProductPopupFilterWidgetSliverPersistentHeader(BuildContext context) {
    return SliverPersistentHeader(
    pinned: true,
    delegate: SliverDelegate(
      height: 50,
      child: Align(
        alignment: Alignment.topLeft,
        child: Container(
            color: Theme.of(context).scaffoldBackgroundColor,
            child: const ProductPopupFilterWidget()),
      ),
    ));
  }
}

class _SigmaHomeHeader extends StatelessWidget {
  const _SigmaHomeHeader();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark =
        Provider.of<ThemeController>(context, listen: false).darkTheme;
    return SizedBox(
      height: 64,
      width: double.infinity,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Center(
            child: ColorFiltered(
              colorFilter: ColorFilter.mode(
                isDark ? Colors.white : theme.primaryColor,
                BlendMode.srcIn,
              ),
              child: Image.asset(
                Images.logoWithNameImage,
                width: 148,
                fit: BoxFit.contain,
              ),
            ),
          ),
          _buildThemePositioned(theme),
        ],
      ),
    );
  }

  Positioned _buildThemePositioned(ThemeData theme) {
    return Positioned(
      left: 22,
      child: Consumer<NotificationController>(
        builder: (context, notificationController, _) {
          final hasNotifications = notificationController
                  .notificationModel?.notification?.isNotEmpty ??
              false;
          return InkWell(
            borderRadius: BorderRadius.circular(22),
            onTap: () => RouterHelper.getNotificationRoute(
                action: RouteAction.push),
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: theme.cardColor,
                shape: BoxShape.circle,
                border: Border.all(color: theme.dividerColor),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: .06),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: _buildNotificationsNoneRoundedStack(theme, hasNotifications),
            ),
          );
        },
      ),
    );
  }

  Stack _buildNotificationsNoneRoundedStack(ThemeData theme, bool hasNotifications) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Center(
          child: Icon(
            Icons.notifications_none_rounded,
            color: theme.primaryColor,
            size: 24,
          ),
        ),
        if (hasNotifications)
          Positioned(
            top: 8,
            right: 9,
            child: Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(
                color: theme.colorScheme.error,
                shape: BoxShape.circle,
                border: Border.all(color: theme.cardColor),
              ),
            ),
          ),
      ],
    );
  }
}

class SliverDelegate extends SliverPersistentHeaderDelegate {
  Widget child;
  double height;
  SliverDelegate({required this.child, this.height = 50});

  @override
  Widget build(
      BuildContext context, double shrinkOffset, bool overlapsContent) {
    return child;
  }

  @override
  double get maxExtent => height;

  @override
  double get minExtent => height;

  @override
  bool shouldRebuild(SliverDelegate oldDelegate) {
    return oldDelegate.maxExtent != height ||
        oldDelegate.minExtent != height ||
        child != oldDelegate.child;
  }
}

class SliverSearchDelegate extends SliverPersistentHeaderDelegate {
  Widget child;
  double height;
  SliverSearchDelegate({required this.child, this.height = 70});

  @override
  Widget build(
      BuildContext context, double shrinkOffset, bool overlapsContent) {
    return child;
  }

  @override
  double get maxExtent => height;

  @override
  double get minExtent => height;

  @override
  bool shouldRebuild(covariant SliverSearchDelegate oldDelegate) {
    return oldDelegate.height != height || oldDelegate.child != child;
  }
}
