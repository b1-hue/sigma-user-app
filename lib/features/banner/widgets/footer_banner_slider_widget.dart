import 'package:carousel_slider/carousel_slider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_sixvalley_ecommerce/common/basewidget/custom_image_widget.dart';
import 'package:flutter_sixvalley_ecommerce/features/banner/controllers/banner_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/banner/domain/models/banner_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/banner/widgets/single_banner_widget.dart';
import 'package:flutter_sixvalley_ecommerce/theme/controllers/theme_controller.dart';
import 'package:flutter_sixvalley_ecommerce/utill/dimensions.dart';
import 'package:provider/provider.dart';

class FooterBannerSliderWidget extends StatelessWidget {
  const FooterBannerSliderWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final double width = MediaQuery.of(context).size.width;

    return Column(children: [
      Consumer<BannerController>(
        builder: (context, bannerProvider, child) =>
            _buildBannerContent(context, bannerProvider, width),
      ),
      const SizedBox(height: 5),
    ]);
  }

  Widget _buildBannerContent(
      BuildContext context, BannerController bannerProvider, double width) {
    List<BannerModel> bannerList = [];

    if ((bannerProvider.footerBannerList?.length ?? 0) > 1) {
      bannerList = bannerProvider.footerBannerList?.sublist(1) ?? [];
    }

    if (bannerList.length == 1) {
      return SingleBannersWidget(bannerModel: bannerList[0]);
    }
    if (bannerList.length > 1) {
      return _buildCarousel(context, bannerProvider, bannerList, width);
    }
    return const SizedBox();
  }

  Widget _buildCarousel(BuildContext context, BannerController bannerProvider,
      List<BannerModel> bannerList, double width) {
    return Stack(children: [
      SizedBox(height: width * 0.4, width: width, child: Column(children: [
        SizedBox(height: width * 0.33, width: width,
          child: CarouselSlider.builder(
            options: _buildCarouselOptions(context),
            itemCount: bannerList.length,
            itemBuilder: (context, index, _) =>
                _buildBannerItem(context, bannerProvider, bannerList, index),
          ),
        ),
      ])),
      if (bannerList.isNotEmpty)
        _buildIndicatorPositioned(context, bannerProvider, bannerList),
    ]);
  }

  CarouselOptions _buildCarouselOptions(BuildContext context) {
    return CarouselOptions(
        aspectRatio: 4 / 1,
        viewportFraction: 0.8,
        autoPlay: true,
        pauseAutoPlayOnTouch: true,
        pauseAutoPlayOnManualNavigate: true,
        pauseAutoPlayInFiniteScroll: true,
        enlargeFactor: .2,
        enlargeCenterPage: true,
        disableCenter: true,
        onPageChanged: (index, reason) {
          Provider.of<BannerController>(context, listen: false)
              .onChangeFooterBannerIndex(index);
        });
  }

  Widget _buildBannerItem(BuildContext context, BannerController bannerProvider,
      List<BannerModel> bannerList, int index) {
    return InkWell(
      onTap: () {
        if (bannerList[index].resourceId != null) {
          bannerProvider.clickBannerRedirect(
            context,
            bannerList[index].resourceId,
            bannerList[index].resourceType == 'product'
                ? bannerList[index].product
                : null,
            bannerList[index].resourceType,
          );
        }
      },
      child: ClipRRect(
        borderRadius: BorderRadius.circular(Dimensions.paddingSizeSmall),
        child: Container(
            decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(Dimensions.paddingSizeSmall),
                color: Provider.of<ThemeController>(context, listen: false)
                        .darkTheme
                    ? Theme.of(context).primaryColor.withValues(alpha: .1)
                    : Theme.of(context).primaryColor.withValues(alpha: .05)),
            child: CustomImageWidget(
                image: '${bannerList[index].photoFullUrl?.path}')),
      ),
    );
  }

  Widget _buildIndicatorPositioned(BuildContext context,
      BannerController bannerProvider, List<BannerModel> bannerList) {
    return Positioned(bottom: 0, left: 0, right: 0,
      child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        _buildContainer(context),
        Row(mainAxisAlignment: MainAxisAlignment.center,
          children: bannerList.map((banner) {
            int index = bannerList.indexOf(banner);
            return index == bannerProvider.footerBannerIndex ? Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              margin: const EdgeInsets.symmetric(horizontal: 6.0),
              decoration: BoxDecoration(
                  color: Theme.of(context).primaryColor,
                  borderRadius: BorderRadius.circular(50)),
              child: Text("${bannerList.indexOf(banner) + 1}/ ${bannerList.length}",
                style: const TextStyle(color: Colors.white, fontSize: 12),),
            ) : const SizedBox();
          }).toList(),
        ),
        _buildContainer2(context)
      ]),
    );
  }

  Container _buildContainer(BuildContext context) {
    return Container(height: 7, width: 7,
      margin:  const EdgeInsets.symmetric(horizontal: 5.0),
      decoration:  BoxDecoration(color: Theme.of(context).primaryColor.withValues(alpha:0.2),
        shape: BoxShape.circle,
      ),
    );
  }

  Container _buildContainer2(BuildContext context) {
    return Container(height: 7, width: 7,
      margin:  const EdgeInsets.symmetric(horizontal: 5.0),
      decoration:  BoxDecoration(color: Theme.of(context).primaryColor.withValues(alpha:0.2),
        shape: BoxShape.circle,
      ),
    );
  }
}
