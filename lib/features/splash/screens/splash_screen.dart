import 'dart:io';
import 'package:flutter_sixvalley_ecommerce/theme/sigma_care_tokens.dart';

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_sixvalley_ecommerce/features/splash/controllers/splash_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/splash/domain/models/config_model.dart';
import 'package:flutter_sixvalley_ecommerce/helper/network_info.dart';
import 'package:flutter_sixvalley_ecommerce/helper/route_healper.dart';
import 'package:flutter_sixvalley_ecommerce/main.dart';
import 'package:flutter_sixvalley_ecommerce/push_notification/models/notification_body.dart';
import 'package:flutter_sixvalley_ecommerce/features/auth/controllers/auth_controller.dart';
import 'package:flutter_sixvalley_ecommerce/theme/controllers/theme_controller.dart';
import 'package:flutter_sixvalley_ecommerce/utill/app_constants.dart';
import 'package:flutter_sixvalley_ecommerce/utill/images.dart';
import 'package:flutter_sixvalley_ecommerce/common/basewidget/no_internet_screen_widget.dart';
import 'package:provider/provider.dart';

class SplashScreen extends StatefulWidget {
  final NotificationBody? body;
  const SplashScreen({super.key, this.body});

  @override
  SplashScreenState createState() => SplashScreenState();
}

class SplashScreenState extends State<SplashScreen> {
  final GlobalKey<ScaffoldMessengerState> _globalKey = GlobalKey();
  // late StreamSubscription<ConnectivityResult> _onConnectivityChanged;

  @override
  void initState() {
    super.initState();

    // bool firstTime = true;
    // _onConnectivityChanged = Connectivity().onConnectivityChanged.listen((ConnectivityResult result) {
    //   if(!firstTime) {
    //     bool isNotConnected = result != ConnectivityResult.wifi && result != ConnectivityResult.mobile;
    //     isNotConnected ? const SizedBox() : ScaffoldMessenger.of(context).hideCurrentSnackBar();
    //     ScaffoldMessenger.of(context).showSnackBar(SnackBar(
    //       backgroundColor: isNotConnected ? Colors.red : Colors.green,
    //       duration: Duration(seconds: isNotConnected ? 6000 : 3),
    //       content: Text(isNotConnected ? getTranslated('no_connection', context)! : getTranslated('connected', context)!,
    //         textAlign: TextAlign.center)));
    //     if(!isNotConnected) {
    //       _route();
    //     }
    //   }
    //   firstTime = false;
    // });

    _initializeAsync();
  }

  Future<void> _initializeAsync() async {
    // Keep the branded entrance visible long enough to feel intentional while
    // still keeping the application startup fast.
    await Future.delayed(const Duration(milliseconds: 1500));
    if (mounted) _route();
  }

  @override
  void dispose() {
    super.dispose();
    // _onConnectivityChanged.cancel();
  }

  void _route() {
    // The API call is the connectivity check on web.
    if (!kIsWeb) NetworkInfo.checkConnectivity(context);
    context.read<SplashController>().initConfig(
      context,
      _onCachedConfig,
      _onRemoteConfig,
    );
  }

  String _minimumVersion(UserAppVersionControl? version) {
    if (!kIsWeb && Platform.isAndroid) {
      return version?.forAndroid?.version ?? '0';
    }
    if (!kIsWeb && Platform.isIOS) {
      return version?.forIos?.version ?? '0';
    }
    return '0';
  }

  void _onCachedConfig(ConfigModel? cached) {
    if (!mounted) return;
    final splash = context.read<SplashController>();
    final minimum = _minimumVersion(splash.configModel?.userAppVersionControl);
    splash.initSharedPrefData();
    final config = splash.configModel;
    Future<void>.delayed(Duration.zero, () async {
      if (!mounted) return;
      if (_routeSystemGate(minimum, config, splash.isConfigCall)) return;
      if (!_routeAccount(splash, cached: true)) {
        await _routeCachedGuest();
      }
    });
  }

  Future<void> _onRemoteConfig(ConfigModel? response) async {
    if (!mounted) return;
    final splash = context.read<SplashController>();
    final minimum = _minimumVersion(splash.configModel?.userAppVersionControl);
    splash.initSharedPrefData();
    final config = splash.configModel;
    final wasInMaintenance = response?.localMaintenanceMode == true;
    if (_routeSystemGate(minimum, config, wasInMaintenance)) return;
    if (response?.hasLocaldb == true) {
      if (wasInMaintenance && !_customerMaintenance(config)) {
        await _routeRemoteGuest();
      }
      return;
    }
    if (!_routeAccount(splash, cached: false)) {
      await _routeRemoteGuest();
    }
  }

  bool _customerMaintenance(ConfigModel? config) {
    final data = config?.maintenanceModeData;
    return data?.maintenanceStatus == 1 &&
        data?.selectedMaintenanceSystem?.customerApp == 1;
  }

  bool _routeSystemGate(String minimum, ConfigModel? config, bool handled) {
    if (compareVersions(minimum, AppConstants.appVersion) == 1) {
      RouterHelper.getUpdateRoute(action: RouteAction.pushReplacement);
      return true;
    }
    if (_customerMaintenance(config) && !handled) {
      RouterHelper.getMaintenanceRoute(action: RouteAction.pushReplacement);
      return true;
    }
    return false;
  }

  bool _routeAccount(SplashController splash, {required bool cached}) {
    final auth = context.read<AuthController>();
    if (auth.isLoggedIn()) {
      auth.updateToken(Get.context!);
      _routeNotification(cached ? RouteAction.pushReplacement : RouteAction.push);
      return true;
    }
    if (splash.showIntro() != true) return false;
    RouterHelper.getOnboardingRoute(
      action: RouteAction.pushReplacement,
      indicatorColor: Get.context!.read<ThemeController>().darkTheme
          ? Theme.of(Get.context!).colorScheme.onTertiary
          : Theme.of(Get.context!).hintColor,
      selectedIndicatorColor: Theme.of(Get.context!).primaryColor,
    );
    return true;
  }

  void _routeNotification(RouteAction detailAction) {
    const replace = RouteAction.pushReplacement;
    final body = widget.body;
    if (body == null) {
      RouterHelper.getDashboardRoute(action: replace);
    } else if (body.type == 'order' && body.orderId != null) {
      RouterHelper.getOrderDetailsScreenRoute(
        action: replace,
        orderId: body.orderId!,
      );
    } else if (body.type == 'notification') {
      RouterHelper.getNotificationRoute(action: replace);
    } else if (body.type == 'customer_package') {
      RouterHelper.getMonthlySubscriptionRoute(action: replace);
    } else if (body.type == 'wallet') {
      RouterHelper.getWalletRoute(action: replace, isBackButtonExist: true);
    } else {
      _routeMessageOrRestock(body, detailAction);
    }
  }

  void _routeMessageOrRestock(NotificationBody body, RouteAction action) {
    final productId = int.tryParse(body.productId ?? '');
    if (body.type == 'chatting') {
      RouterHelper.getInboxScreenRoute(
        action: action,
        isBackButtonExist: true,
        fromNotification: true,
        initIndex: body.messageKey == 'message_from_delivery_man' ? 0 : 1,
      );
    } else if (body.type == 'product_restock_update' && productId != null) {
      RouterHelper.getProductDetailsRoute(
        action: action,
        productId: productId,
        slug: body.slug,
        isNotification: true,
      );
    } else {
      RouterHelper.getNotificationRoute(
        action: RouteAction.pushReplacement,
        fromNotification: true,
      );
    }
  }

  Future<void> _routeCachedGuest() async {
    if (Provider.of<AuthController>(Get.context!, listen: false)
        .hasVerifiedGuestSession) {
      RouterHelper.getDashboardRoute(
        action: RouteAction.pushReplacement,
      );
    } else {
      await Provider.of<AuthController>(
        Get.context!,
        listen: false,
      ).getGuestIdUrl();
      RouterHelper.getDashboardRoute(
        action: RouteAction.pushReplacement,
      );
    }
  }

  Future<void> _routeRemoteGuest() async {
    if (Provider.of<AuthController>(Get.context!, listen: false)
        .hasVerifiedGuestSession) {
      RouterHelper.getDashboardRoute(
        action: RouteAction.pushReplacement,
      );
    } else {
      await Provider.of<AuthController>(
        Get.context!,
        listen: false,
      ).getGuestIdUrl();
      RouterHelper.getDashboardRoute(
        action: RouteAction.pushNamedAndRemoveUntil,
      );
    }
  }

  int compareVersions(String version1, String version2) {
    List<String> v1Components = version1.split('.');
    List<String> v2Components = version2.split('.');

    int maxLength = v1Components.length > v2Components.length
        ? v1Components.length
        : v2Components.length;

    for (int i = 0; i < maxLength; i++) {
      int v1Part =
          i < v1Components.length ? int.tryParse(v1Components[i]) ?? 0 : 0;
      int v2Part =
          i < v2Components.length ? int.tryParse(v2Components[i]) ?? 0 : 0;

      if (v1Part > v2Part) return 1;
      if (v1Part < v2Part) return -1;
    }

    return 0;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _globalKey,
      body: Provider.of<SplashController>(context).hasConnection
          ? SplashWidget()
          : const NoInternetOrDataScreenWidget(
              isNoInternet: true,
              child: SplashScreen(),
            ),
    );
  }
}

class SplashWidget extends StatefulWidget {
  const SplashWidget({super.key});

  @override
  State<SplashWidget> createState() => _SplashWidgetState();
}

class _SplashWidgetState extends State<SplashWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _backgroundOpacity;
  late final Animation<double> _logoOpacity;
  late final Animation<double> _logoScale;
  late final Animation<Offset> _logoOffset;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1250),
    )..forward();

    _backgroundOpacity = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0, .55, curve: Curves.easeOut),
    );
    _logoOpacity = CurvedAnimation(
      parent: _controller,
      curve: const Interval(.18, .82, curve: Curves.easeOut),
    );
    _logoScale = Tween<double>(begin: .94, end: 1).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(.18, 1, curve: Curves.easeOutCubic),
      ),
    );
    _logoOffset =
        Tween<Offset>(begin: const Offset(0, .09), end: Offset.zero).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(.18, 1, curve: Curves.easeOutCubic),
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: SigmaCare.primaryDark,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
      child: _buildColoredBox(),
    );
  }

  ColoredBox _buildColoredBox() {
    return ColoredBox(
      color: SigmaCare.primary,
      child: Stack(
        fit: StackFit.expand,
        children: [
          FadeTransition(
            opacity: _backgroundOpacity,
            child: Image.asset(
              'assets/images/sigma_splash_background.png',
              fit: BoxFit.cover,
              alignment: Alignment.center,
            ),
          ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x14001255),
                  Color(0x00001255),
                  Color(0x30001255),
                ],
                stops: [0, .46, 1],
              ),
            ),
          ),
          _buildLogoWithNameImageSafeArea(),
          _buildLinearProgressIndicatorPositioned(),
        ],
      ),
    );
  }

  SafeArea _buildLogoWithNameImageSafeArea() {
    return SafeArea(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final logoWidth = (constraints.maxWidth * .74).clamp(
            250.0,
            400.0,
          );
          return Align(
            alignment: Alignment.center,
            child: FadeTransition(
              opacity: _logoOpacity,
              child: SlideTransition(
                position: _logoOffset,
                child: ScaleTransition(
                  scale: _logoScale,
                  child: RepaintBoundary(
                    child: SizedBox(
                      width: logoWidth,
                      child: ColorFiltered(
                        colorFilter: const ColorFilter.mode(
                          Colors.white,
                          BlendMode.srcIn,
                        ),
                        child: Image.asset(
                          Images.logoWithNameImage,
                          fit: BoxFit.contain,
                          filterQuality: FilterQuality.high,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Positioned _buildLinearProgressIndicatorPositioned() {
    return Positioned(
      left: 0,
      right: 0,
      bottom: 32,
      child: FadeTransition(
        opacity: _logoOpacity,
        child: const Center(
          child: SizedBox(
            width: 34,
            child: LinearProgressIndicator(
              minHeight: 2,
              borderRadius: BorderRadius.all(Radius.circular(20)),
              backgroundColor: Color(0x30FFFFFF),
              color: Colors.white,
            ),
          ),
        ),
      ),
    );
  }
}
