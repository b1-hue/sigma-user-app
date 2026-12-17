import 'package:flutter/material.dart';
import 'package:flutter_sixvalley_ecommerce/features/splash/controllers/splash_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/splash/domain/models/config_model.dart';
import 'package:flutter_sixvalley_ecommerce/helper/route_healper.dart';
import 'package:flutter_sixvalley_ecommerce/localization/language_constrants.dart';
import 'package:flutter_sixvalley_ecommerce/utill/custom_themes.dart';
import 'package:flutter_sixvalley_ecommerce/utill/dimensions.dart';
import 'package:flutter_sixvalley_ecommerce/utill/images.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

class MaintenanceScreen extends StatefulWidget {
  const MaintenanceScreen({super.key});

  @override
  State<MaintenanceScreen> createState() => _MaintenanceScreenState();
}

class _MaintenanceScreenState extends State<MaintenanceScreen> with WidgetsBindingObserver {

  @override
  void initState() {
    WidgetsBinding.instance.addObserver(this);

    super.initState();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }


  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      final SplashController splashController = Provider.of<SplashController>(context, listen: false);
      splashController.initConfig(context, null, null).then((bool isSuccess) {
        if(isSuccess){
          final config = splashController.configModel!;
          if(config.maintenanceModeData?.maintenanceStatus == 0) {
            RouterHelper.getDashboardRoute(action: RouteAction.pushReplacement);
          }
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final ConfigModel? configModel = Provider.of<SplashController>(context).configModel;
    Provider.of<SplashController>(context, listen: false).setMaintenanceContext(context);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        Provider.of<SplashController>(context,listen: false).removeMaintenanceContext();
        return;
      },
      child: Scaffold(
        body: Padding(padding: EdgeInsets.all(MediaQuery.of(context).size.height * 0.025),
          child: Center(child: _buildMaintenanceContent(configModel, size, context)),
        ),
      ),
    );
  }

  Widget _buildMaintenanceContent(ConfigModel? configModel, Size size, BuildContext context) {
    return Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      Image.asset(Images.maintenance, width: 200, height: 200),
      ..._buildTitleWidgets(configModel, context),
      const SizedBox(height: Dimensions.paddingSizeExtraSmall),
      ..._buildBodyWidgets(configModel, size, context),
      ..._buildContactWidgets(configModel, size, context),
    ]);
  }

  List<Widget> _buildTitleWidgets(ConfigModel? configModel, BuildContext context) {
    final message = configModel?.maintenanceModeData?.maintenanceMessages?.maintenanceMessage;
    if (message != null && message.isNotEmpty) {
      return _buildConfigModelChildren(configModel!, context);
    }
    if (message == null) {
      return _buildMaintenanceTitleChildren(context);
    }
    return const [];
  }

  List<Widget> _buildBodyWidgets(ConfigModel? configModel, Size size, BuildContext context) {
    final body = configModel?.maintenanceModeData?.maintenanceMessages?.messageBody;
    if (body != null && body.isNotEmpty) {
      return [
        Text(body, textAlign: TextAlign.justify, style: titilliumRegular),
        SizedBox(height: size.height * 0.07),
      ];
    }
    if (body == null) {
      return [
        Text(getTranslated('maintenance_body', context)!,
            textAlign: TextAlign.justify, style: titilliumRegular),
        SizedBox(height: size.height * 0.07),
      ];
    }
    return const [];
  }

  List<Widget> _buildContactWidgets(ConfigModel? configModel, Size size, BuildContext context) {
    final messages = configModel?.maintenanceModeData?.maintenanceMessages;
    final widgets = <Widget>[];
    if (messages?.businessEmail == 1 || messages?.businessNumber == 1) {
      widgets.addAll(_buildAnyQueryFeelFreeToCallChildren(configModel, size, context));
    }
    if (messages?.businessNumber == 1) {
      widgets.add(_buildLaunchUrlInkWell2(context, configModel));
    }
    if (messages?.businessEmail == 1) {
      widgets.add(const SizedBox(height: Dimensions.paddingSizeExtraSmall));
      widgets.add(_buildLaunchUrlInkWell(context, configModel!));
    }
    return widgets;
  }

  List<Widget> _buildConfigModelChildren(ConfigModel configModel, BuildContext context) {
    return [
      Text(configModel.maintenanceModeData?.maintenanceMessages?.maintenanceMessage ?? '', style: titilliumBold.copyWith(
        fontSize: Dimensions.fontSizeLarge, color: Theme.of(context).textTheme.bodyLarge!.color),
        textAlign: TextAlign.center,
      ),
    ];
  }

  List<Widget> _buildMaintenanceTitleChildren(BuildContext context) {
    return [
      Text(getTranslated('maintenance_title', context)!, style: titilliumBold.copyWith(
          fontSize: Dimensions.fontSizeLarge, color: Theme.of(context).textTheme.bodyLarge!.color),
        textAlign: TextAlign.center,
      ),
    ];
  }

  List<Widget> _buildAnyQueryFeelFreeToCallChildren(ConfigModel? configModel, Size size, BuildContext context) {
    return [
    if( (configModel?.maintenanceModeData?.maintenanceMessages?.maintenanceMessage != null && configModel!.maintenanceModeData!.maintenanceMessages!.maintenanceMessage!.isNotEmpty) ||
    (configModel?.maintenanceModeData?.maintenanceMessages?.messageBody != null && configModel!.maintenanceModeData!.maintenanceMessages!.messageBody!.isNotEmpty)) ...[

      Row(
        children: List.generate(size.width ~/10, (index) => Expanded(
        child: Container(
        color: index%2==0?Colors.transparent :Theme.of(context).hintColor.withValues(alpha:0.2), height: 2),
        )),
      ),
      const SizedBox(height: Dimensions.paddingSizeExtraLarge),
      ],


      Text(getTranslated('any_query_feel_free_to_call', context)!,
        style: titleRegular.copyWith(
          fontSize: Dimensions.fontSizeSmall,
          color: Theme.of(context).textTheme.bodyMedium?.color,
        ),
      ),
      const SizedBox(height: Dimensions.paddingSizeDefault),
    ];
  }

  InkWell _buildLaunchUrlInkWell2(BuildContext context, ConfigModel? configModel) {
    return InkWell(
      onTap: (){
        launchUrl(Uri.parse(
          'tel:${Provider.of<SplashController>(context, listen: false).configModel!.companyPhone}',
        ), mode: LaunchMode.externalApplication);
      },
      child: Text(configModel?.companyPhone ?? "",
        style: titleRegular.copyWith(
          color: Theme.of(context).colorScheme.outline,
          fontSize: Dimensions.fontSizeDefault,
          decoration: TextDecoration.underline,
          decorationColor: Theme.of(context).colorScheme.outline,
        ),
      ),
    );
  }

  InkWell _buildLaunchUrlInkWell(BuildContext context, ConfigModel configModel) {
    return InkWell(
      onTap: (){
        launchUrl(Uri.parse(
          'mailto:${Provider.of<SplashController>(context, listen: false).configModel!.companyEmail}',
        ), mode: LaunchMode.externalApplication);
      },

      child: Text(configModel.companyEmail ?? "",
        style: titleRegular.copyWith(
          color: Theme.of(context).colorScheme.outline,
          fontSize: Dimensions.fontSizeDefault,
          decoration: TextDecoration.underline,
          decorationColor: Theme.of(context).colorScheme.outline,
        ),
      ),
    );
  }
}
