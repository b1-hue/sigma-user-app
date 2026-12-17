import 'package:flutter/material.dart';
import 'package:flutter_sixvalley_ecommerce/helper/color_helper.dart';
import 'package:flutter_sixvalley_ecommerce/localization/language_constrants.dart';
import 'package:flutter_sixvalley_ecommerce/theme/controllers/theme_controller.dart';
import 'package:flutter_sixvalley_ecommerce/utill/custom_themes.dart';
import 'package:flutter_sixvalley_ecommerce/utill/dimensions.dart';
import 'package:flutter_sixvalley_ecommerce/utill/images.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:provider/provider.dart';

typedef _CountdownParts = ({int? days, int? hours, int? minutes, int? seconds});

BoxDecoration _buildFlashDecoration(BuildContext context) {
  return BoxDecoration(
    borderRadius: const BorderRadius.all(Radius.circular(Dimensions.paddingSizeSmall)),
    color: Theme.of(context).primaryColor,
    gradient: LinearGradient(colors: [
      Theme.of(context).primaryColor,
      ColorHelper.blendColors(Colors.white, Theme.of(context).primaryColor, 0.8),
      ColorHelper.blendColors(Colors.white, Theme.of(context).primaryColor, 0.9),
    ]),
  );
}

class TitleRowWidget extends StatelessWidget {
  final String? title;
  final Function? icon;
  final Function? onTap;
  final Duration? eventDuration;
  final bool? isDetailsPage;
  final bool isFlash;
  final Color? titleColor;
  final bool isBackExist;
  const TitleRowWidget({super.key, required this.title,this.icon, this.onTap, this.eventDuration, this.isDetailsPage, this.isFlash = false, this.titleColor, this.isBackExist = false});

  @override
  Widget build(BuildContext context) {
    final parts = _resolveCountdownParts();
    return Container(
      width: MediaQuery.of(context).size.width,
      decoration: isFlash ? _buildFlashDecoration(context) : null,
      child: Stack(children: [
        ..._buildBackgroundShapes(context),
        Positioned(child: Align(alignment: Alignment.center, child: Padding(
          padding: EdgeInsets.symmetric(horizontal: isBackExist ? Dimensions.paddingSizeExtraSmall : Dimensions.paddingSizeDefault),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.start,
            children: _buildRowChildren(context, parts),
          ),
        ))),
      ]),
    );
  }

  _CountdownParts _resolveCountdownParts() {
    final duration = eventDuration;
    if (duration == null) {
      return (days: null, hours: null, minutes: null, seconds: null);
    }
    final days = duration.inDays;
    final hours = duration.inHours - days * 24;
    final minutes = duration.inMinutes - (24 * days * 60) - (hours * 60);
    final seconds = duration.inSeconds -
        (24 * days * 60 * 60) -
        (hours * 60 * 60) -
        (minutes * 60);
    return (days: days, hours: hours, minutes: minutes, seconds: seconds);
  }

  List<Widget> _buildBackgroundShapes(BuildContext context) {
    if (eventDuration == null ||
        Provider.of<ThemeController>(context, listen: false).darkTheme) {
      return const [];
    }
    return [
      Positioned(bottom: -20, left: -6, child: SizedBox(
        width: 60,
        child: Image.asset(Images.currentShape, opacity: const AlwaysStoppedAnimation(.05)),
      )),
      _buildCurrentShapePositioned(context),
      Positioned(right: -2, top: -5, child: SizedBox(
        width: 25,
        child: Image.asset(Images.currentShape, opacity: const AlwaysStoppedAnimation(.17)),
      )),
    ];
  }

  List<Widget> _buildRowChildren(BuildContext context, _CountdownParts parts) {
    return [
      if (isBackExist) _buildArrowBackIosNewRoundedIconButton2(context),
      _buildBodyLargeExpanded(context),
      const SizedBox(width: Dimensions.paddingSizeExtraSmall),
      isFlash ? Image.asset(Images.flashDeal, scale: 4) : const SizedBox(),
      _buildTimerFlexible(context, parts),
      icon != null ? _buildFilterImageInkWell(context) : const SizedBox.shrink(),
      onTap != null && isFlash
          ? _buildArrowForwardIosRoundedInkWell2()
          : onTap != null && !isFlash
              ? _buildVIEWALLPadding(context)
              : const SizedBox.shrink(),
    ];
  }

  Widget _buildTimerFlexible(BuildContext context, _CountdownParts parts) {
    return Flexible(
      child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        eventDuration == null
            ? const Expanded(child: SizedBox.shrink())
            : Padding(
                padding: const EdgeInsets.symmetric(vertical: Dimensions.paddingSizeSmall),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: _buildTimerRowChildren(context, parts),
                ),
              ),
      ]),
    );
  }

  List<Widget> _buildTimerRowChildren(BuildContext context, _CountdownParts parts) {
    return [
      const SizedBox(width: 5),
      TimerBox(time: parts.days, day: getTranslated('day', context), isDetailsPage: isDetailsPage),
      _buildColon(context),
      TimerBox(time: parts.hours, day: getTranslated('hour', context), isDetailsPage: isDetailsPage),
      _buildColon(context),
      TimerBox(time: parts.minutes, day: getTranslated('min', context), isDetailsPage: isDetailsPage),
      _buildColon(context),
      TimerBox(time: parts.seconds, day: getTranslated('sec', context), isDetailsPage: isDetailsPage),
      const SizedBox(width: 5),
    ];
  }

  Padding _buildColon(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: Dimensions.paddingSizeSmall),
      child: Text(isFlash ? '' : ':', style: TextStyle(color: Theme.of(context).primaryColor)),
    );
  }

  Positioned _buildCurrentShapePositioned(BuildContext context) {
    return Positioned(
      top: 5, left: MediaQuery.of(context).size.width / 3,
      child: SizedBox(width: 35, child: Image.asset(
        Images.currentShape, opacity: const AlwaysStoppedAnimation(.15),
      )),
    );
  }

  IconButton _buildArrowBackIosNewRoundedIconButton2(BuildContext context) {
    return IconButton(
      icon: const Icon(
        Icons.arrow_back_ios_new_rounded, size: 18,
        color: Colors.white,
      ), onPressed: ()=> Navigator.maybePop(context),
    );
  }

  InkWell _buildFilterImageInkWell(BuildContext context) {
    return InkWell(
    onTap: icon as void Function()?,
    child: Padding(padding: const EdgeInsets.symmetric(horizontal: 15),
        child:  SvgPicture.asset(Images.filterImage,
            height: Dimensions.iconSizeDefault,
            width: Dimensions.iconSizeDefault,
            colorFilter: ColorFilter.mode(Theme.of(context).textTheme.bodyMedium!.color!, BlendMode.srcIn))));
  }

  InkWell _buildArrowForwardIosRoundedInkWell2() {
    return InkWell(
      onTap: onTap as void Function()?,
      child: const SizedBox(height: 20, width: 20, child: Align(
        alignment: Alignment.centerRight,
        child: Icon(Icons.arrow_forward_ios_rounded, size: 16, color: Colors.white),
      )),
    );
  }

  Expanded _buildBodyLargeExpanded(BuildContext context) {
    return Expanded(
      child: Text(title!,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: robotoBold.copyWith(
        fontSize: isFlash ? Dimensions.fontSizeSmall : Dimensions.fontSizeLarge,
        color: titleColor ?? (isFlash? Colors.white : Theme.of(context).textTheme.bodyLarge?.color),
      )),
    );
  }

  Padding _buildVIEWALLPadding(BuildContext context) {
    return Padding(padding: const EdgeInsets.symmetric(horizontal: 0),
      child: InkWell(onTap: onTap as void Function()?,
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          isDetailsPage == null ? Text(getTranslated('VIEW_ALL', context)!,
              style: titilliumRegular.copyWith(color: Theme.of(context).primaryColor,
                fontSize: Dimensions.fontSizeDefault,)) : const SizedBox.shrink(),
        ]),
      ),
    );
  }
}

class TimerBox extends StatelessWidget{
  final int? time;
  final bool isBorder;
  final String? day;
  final bool? isDetailsPage;

  const TimerBox({super.key, required this.time, this.isBorder = false, this.day,  this.isDetailsPage = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeExtraSmall),
      decoration: BoxDecoration(
        border: isBorder ? Border.all(width: 2, color: Theme.of(context).textTheme.bodyMedium!.color!) : null,
        borderRadius: BorderRadius.circular(3),
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 30,height: 30,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: (isDetailsPage != null && Provider.of<ThemeController>(context, listen: false).darkTheme) ?
                Theme.of(context).primaryColor.withValues(alpha: .12) : (isDetailsPage != null && !Provider.of<ThemeController>(context, listen: false).darkTheme) ?
                Theme.of(context).primaryColor : Colors.white,

                borderRadius: BorderRadius.circular(50),),
              child: Text(time! < 10 ? '0$time' : time.toString(),
                style: textBold.copyWith(
                  color: (isDetailsPage ?? false) ? Colors.white : isBorder ? Theme.of(context).textTheme.bodyMedium?.color : Theme.of(context).primaryColor,
                  fontSize: Dimensions.fontSizeExtraSmall,
                ),
              ),
            ),
            Padding(padding: const EdgeInsets.only(top: Dimensions.paddingSizeExtraSmall),
              child: Text(day!, style: textBold.copyWith(color: isDetailsPage != null ?
              Theme.of(context).textTheme.bodyLarge?.color : isBorder ?
              Theme.of(context).textTheme.bodyMedium?.color : Colors.white.withValues(alpha:.5),
              fontSize: Dimensions.fontSizeExtraSmall,)
              ),
            ),
          ],
        ),
      ),
    );
  }
}



class FlashDealBar extends StatelessWidget {
  final String title;
  final Duration? eventDuration;
  final VoidCallback? onTap;
  final bool? isDetailsPage;
  final bool isBackExist;

  const FlashDealBar({
    super.key,
    required this.title,
    this.eventDuration,
    this.onTap,
    this.isDetailsPage,
    this.isBackExist = false,
  });

  @override
  Widget build(BuildContext context) {
    final parts = _resolveCountdownParts();
    return Container(
      width: MediaQuery.of(context).size.width,
      decoration: _buildFlashDecoration(context),
      child: Stack(
        children: [
          // Background Decorative Shapes
          if (eventDuration != null && !Provider.of<ThemeController>(context, listen: false).darkTheme) ..._buildCurrentShapeChildren(context),

          Padding(
            padding: EdgeInsets.symmetric(
              horizontal: isBackExist ? Dimensions.paddingSizeExtraSmall : Dimensions.paddingSizeDefault,
              vertical: Dimensions.paddingSizeExtraSmall,
            ),
            child: Row(
              children: _buildRowChildren(context, parts),
            ),
          ),
        ],
      ),
    );
  }

  _CountdownParts _resolveCountdownParts() {
    final duration = eventDuration;
    if (duration == null) {
      return (days: null, hours: null, minutes: null, seconds: null);
    }
    return (
      days: duration.inDays,
      hours: duration.inHours % 24,
      minutes: duration.inMinutes % 60,
      seconds: duration.inSeconds % 60,
    );
  }

  List<Widget> _buildRowChildren(BuildContext context, _CountdownParts parts) {
    return [
      if (isBackExist) _buildArrowBackIosNewRoundedIconButton(context),
      Expanded(
        child: _buildText(),
      ),
      const SizedBox(width: Dimensions.paddingSizeExtraSmall),
      Image.asset(Images.flashDeal, scale: 4),
      if (eventDuration != null) _buildTimerRow(context, parts),
      if (onTap != null) _buildArrowForwardIosRoundedInkWell(),
    ];
  }

  Widget _buildTimerRow(BuildContext context, _CountdownParts parts) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const SizedBox(width: 5),
        TimerBox(time: parts.days, day: getTranslated('day', context), isDetailsPage: isDetailsPage),
        const SizedBox(width: 2),
        TimerBox(time: parts.hours, day: getTranslated('hour', context), isDetailsPage: isDetailsPage),
        const SizedBox(width: 2),
        TimerBox(time: parts.minutes, day: getTranslated('min', context), isDetailsPage: isDetailsPage),
        const SizedBox(width: 2),
        TimerBox(time: parts.seconds, day: getTranslated('sec', context), isDetailsPage: isDetailsPage),
        const SizedBox(width: 5),
      ],
    );
  }

  List<Widget> _buildCurrentShapeChildren(BuildContext context) {
    return [
      Positioned(bottom: -20, left: -6, child: SizedBox(
        width: 60, child: Image.asset(Images.currentShape, opacity: const AlwaysStoppedAnimation(.05)),
      )),
      Positioned(top: 5, left: MediaQuery.of(context).size.width / 3, child: SizedBox(
        width: 35, child: Image.asset(Images.currentShape, opacity: const AlwaysStoppedAnimation(.15),),
      )),
      Positioned(right: -2, top: -5, child: SizedBox(
        width: 25, child: Image.asset(Images.currentShape, opacity: const AlwaysStoppedAnimation(.17)),
      )),
    ];
  }

  IconButton _buildArrowBackIosNewRoundedIconButton(BuildContext context) {
    return IconButton(
      icon: const Icon(
        Icons.arrow_back_ios_new_rounded,
        size: 18,
        color: Colors.white,
      ),
      onPressed: () => Navigator.of(context).pop(),
    );
  }

  InkWell _buildArrowForwardIosRoundedInkWell() {
    return InkWell(
      onTap: onTap,
      child: const Padding(
        padding: EdgeInsets.only(left: Dimensions.paddingSizeExtraSmall),
        child: Icon(Icons.arrow_forward_ios_rounded, size: 16, color: Colors.white),
      ),
    );
  }

  Text _buildText() {
    return Text(
      title,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: robotoBold.copyWith(
        fontSize: Dimensions.fontSizeSmall,
        color: Colors.white,
      ),
    );
  }
}