import 'package:flutter/material.dart';
import 'package:flutter_sixvalley_ecommerce/theme/controllers/theme_controller.dart';
import 'package:flutter_sixvalley_ecommerce/utill/dimensions.dart';
import 'package:provider/provider.dart';
import 'package:shimmer/shimmer.dart';

class OrderDetailsShimmer extends StatelessWidget {

  const OrderDetailsShimmer({super.key, });

  @override
  Widget build(BuildContext context) {
    return Padding(padding: const EdgeInsets.only(bottom: Dimensions.paddingSizeSmall),
      child: SingleChildScrollView(
        child: Column(children: [_buildBody(context)]),
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    return SizedBox(height: MediaQuery.of(context).size.height,
      child: Container(margin: const EdgeInsets.all(5),
        decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            color: _shimmerSurface(context),
            boxShadow: [BoxShadow(color: Colors.grey.withValues(alpha:0.3), spreadRadius: 1, blurRadius: 5)]),
        child: Shimmer.fromColors(
          baseColor: Theme.of(context).cardColor,
          highlightColor: Theme.of(context).colorScheme.surfaceContainerHighest,
          enabled: true,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            _buildHeaderBar(context),
            _buildImagePlaceholder(context),
            _buildRow(context),
            ..._buildTextLines(context),
          ]),
        ),
      ),
    );
  }

  Color _shimmerSurface(BuildContext context) {
    return Provider.of<ThemeController>(context).darkTheme ?
      Theme.of(context).primaryColor.withValues(alpha:.05) :
      Theme.of(context).cardColor;
  }

  Padding _buildHeaderBar(BuildContext context) {
    return Padding(padding: const EdgeInsets.symmetric(vertical: 10),
      child: Container(height: 30, padding: const EdgeInsets.all(Dimensions.paddingSizeLarge),
          decoration: BoxDecoration(color: _shimmerSurface(context))));
  }

  Padding _buildImagePlaceholder(BuildContext context) {
    return Padding(padding: const EdgeInsets.all(10),
      child: Container(height: 300, padding: const EdgeInsets.all(Dimensions.paddingSizeLarge),
          decoration: BoxDecoration(color: _shimmerSurface(context),
              borderRadius: BorderRadius.circular(10)),),);
  }

  List<Widget> _buildTextLines(BuildContext context) {
    return [
      const SizedBox(height: 50),
      _buildLine(context, 20),
      const SizedBox(height: Dimensions.paddingSizeEight),
      _buildLine(context, 10),
      const SizedBox(height: Dimensions.paddingSizeEight),
      _buildLine(context, 10),
      const SizedBox(height: Dimensions.paddingSizeEight),
      _buildLine(context, 10),
      const SizedBox(height: 30),
      _buildLine(context, 40),
    ];
  }

  Padding _buildLine(BuildContext context, double height) {
    return Padding(padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(height: height,
          width: MediaQuery.of(context).size.width-20,
          color: Theme.of(context).cardColor),);
  }

  Row _buildRow(BuildContext context) {
    return Row(mainAxisAlignment: MainAxisAlignment.start,
    crossAxisAlignment: CrossAxisAlignment.center, children: [


      Padding(padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeSmall),
        child: Container(height: 100, width: 100, decoration: BoxDecoration(
            color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(10)),)),
      const SizedBox(width: Dimensions.paddingSizeEight),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Padding(padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Container(height: 10, width: MediaQuery.of(context).size.width-20, color: Theme.of(context).cardColor),),
          const SizedBox(width: Dimensions.paddingSizeEight),

          Padding(padding: const EdgeInsets.symmetric(vertical: 10),
            child: Container(height: 10, width: MediaQuery.of(context).size.width-20, color: Theme.of(context).cardColor),),
          const SizedBox(width: Dimensions.paddingSizeEight),


          Padding(padding: const EdgeInsets.symmetric(horizontal: 50),
            child: Container(height: 10, width: MediaQuery.of(context).size.width-20, color: Theme.of(context).cardColor),),
          const SizedBox(width: Dimensions.paddingSizeEight)]))]);
  }
}

