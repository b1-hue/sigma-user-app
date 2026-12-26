import 'package:flutter/material.dart';
import 'package:flutter_sixvalley_ecommerce/common/basewidget/custom_button_widget.dart';
import 'package:flutter_sixvalley_ecommerce/common/basewidget/custom_textfield_widget.dart';
import 'package:flutter_sixvalley_ecommerce/common/basewidget/show_custom_snakbar_widget.dart';
import 'package:flutter_sixvalley_ecommerce/features/auth/controllers/auth_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/contact_us/screens/contact_us_screen.dart';
import 'package:flutter_sixvalley_ecommerce/features/auth/domain/models/user_log_data.dart';
import 'package:flutter_sixvalley_ecommerce/features/auth/enums/from_page.dart';
import 'package:flutter_sixvalley_ecommerce/features/auth/widgets/only_social_login_widget.dart';
import 'package:flutter_sixvalley_ecommerce/features/auth/widgets/social_login_widget.dart';
import 'package:flutter_sixvalley_ecommerce/features/home/screens/aster_theme_home_screen.dart';
import 'package:flutter_sixvalley_ecommerce/features/home/screens/home_screens.dart';
import 'package:flutter_sixvalley_ecommerce/features/splash/controllers/splash_controller.dart';
import 'package:flutter_sixvalley_ecommerce/helper/egypt_phone_helper.dart';
import 'package:flutter_sixvalley_ecommerce/helper/number_checker_helper.dart';
import 'package:flutter_sixvalley_ecommerce/helper/route_healper.dart';
import 'package:flutter_sixvalley_ecommerce/localization/controllers/localization_controller.dart';
import 'package:flutter_sixvalley_ecommerce/localization/language_constrants.dart';
import 'package:flutter_sixvalley_ecommerce/main.dart';
import 'package:flutter_sixvalley_ecommerce/utill/custom_themes.dart';
import 'package:flutter_sixvalley_ecommerce/utill/dimensions.dart';
import 'package:flutter_sixvalley_ecommerce/utill/images.dart';
import 'package:provider/provider.dart';

class LoginScreen extends StatefulWidget {
  final bool fromLogout;
  final bool showBackButton;
  final String? fromPage;
  final VoidCallback? onLoginSuccess;
  const LoginScreen(
      {super.key,
      this.fromLogout = false,
      this.fromPage,
      this.onLoginSuccess,
      this.showBackButton = true});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final FocusNode _emailNumberFocus = FocusNode();
  final FocusNode _passwordFocus = FocusNode();

  TextEditingController? _emailPhoneController;
  TextEditingController? _passwordController;
  GlobalKey<FormState>? _formKeyLogin;
  String? countryCode;

  @override
  void initState() {
    super.initState();
    _formKeyLogin = GlobalKey<FormState>();
    _emailPhoneController = TextEditingController();
    _passwordController = TextEditingController();

    final AuthController authController =
        Provider.of<AuthController>(context, listen: false);

    authController.setIsLoading = false;
    authController.setIsPhoneVerificationButttonLoading = false;
    UserLogData? userData = authController.getUserData();
    authController.toggleIsNumberLoginScreenText(value: false, isUpdate: false);

    countryCode = '+20';

    if (userData != null) {
      if (userData.email != null) {
        _emailPhoneController?.text = userData.email ?? '';
      } else if (userData.phoneNumber != null) {
        authController.toggleIsNumberLoginScreenText(isUpdate: false);
        countryCode = '+20';
        _emailPhoneController?.text = userData.phoneNumber ?? '';
      }
      _passwordController!.text = userData.password ?? '';
    }
  }

  @override
  void dispose() {
    _emailNumberFocus.dispose();
    _passwordFocus.dispose();
    _emailPhoneController?.dispose();
    _passwordController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final configModel =
        Provider.of<SplashController>(context, listen: false).configModel!;
    final loginOption = configModel.customerLogin?.loginOption;
    if (loginOption?.manualLogin == 0 && loginOption?.otpLogin == 0) {
      return OnlySocialLoginWidget(
        fromLogout: widget.fromLogout,
        fromPage: widget.fromPage,
        onLoginSuccess: widget.onLoginSuccess,
      );
    }
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) =>
          _handleFromLogoutPopInvokedWithResult(didPop, context),
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: CustomScrollView(slivers: [
              SliverToBoxAdapter(child: _buildLoginCardStack(context, configModel)),
            ]),
          ),
        ),
      ),
    );
  }

  Stack _buildLoginCardStack(BuildContext context, dynamic configModel) {
    final double width = MediaQuery.of(context).size.width;
    return Stack(
      children: [
        if (widget.showBackButton) _buildFromLogoutPositioned(context),
        if (!widget.showBackButton) _buildFromLogoutRow(context),
        Column(children: [
          Padding(
            padding: const EdgeInsets.all(Dimensions.paddingSizeLarge),
            child: Center(
              child: Container(
                width: width > 700 ? 500 : width,
                padding: const EdgeInsets.all(Dimensions.paddingSizeExtraLarge),
                decoration: BoxDecoration(
                  color: Theme.of(context).cardColor,
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(color: Theme.of(context).dividerColor),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: .06),
                      blurRadius: 28,
                      offset: const Offset(0, 12),
                    ),
                  ],
                ),
                child: Consumer<AuthController>(
                  builder: (context, authProvider, _) =>
                      _buildLoginForm(context, authProvider, configModel),
                ),
              ),
            ),
          ),
        ]),
      ],
    );
  }

  Form _buildLoginForm(
    BuildContext context,
    AuthController authProvider,
    dynamic configModel,
  ) {
    final size = MediaQuery.of(context).size;
    final loginOption = configModel.customerLogin?.loginOption;
    return Form(
      key: _formKeyLogin,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
              height: widget.showBackButton
                  ? size.height * 0.1
                  : size.height * 0.05),
          _buildSigmaPrimaryLogoCenter(context),
          const SizedBox(height: 35),
          _buildCustomTextFieldWidgetSelector(authProvider, context),
          const SizedBox(height: Dimensions.paddingSizeLarge),
          _buildPasswordHintCustomTextFieldWidget(context),
          const SizedBox(height: 22),
          _buildRememberRow(authProvider, context),
          _buildAuthProviderRow(authProvider, context),
          const SizedBox(height: 10),
          _buildSignInAction(context, authProvider),
          const SizedBox(height: Dimensions.paddingSizeLarge),
          ..._buildAlternativeLoginSections(context, loginOption),
          _buildCreateAnAccountRow(context),
          const SizedBox(height: Dimensions.paddingSizeLarge),
          Center(child: _buildShowBackButtonInkWell(authProvider, context)),
        ],
      ),
    );
  }

  Widget _buildSignInAction(BuildContext context, AuthController authProvider) {
    if (authProvider.isLoading) {
      return _buildCircularProgressIndicatorCenter(context);
    }
    return CustomButton(
      buttonText: getTranslated('sign_in', context),
      onTap: () => _submitLogin(context, authProvider),
    );
  }

  Future<void> _submitLogin(
      BuildContext context, AuthController authProvider) async {
    final String password = _passwordController!.text.trim();
    final String rawInput = _emailPhoneController!.text.trim();
    if (rawInput.isEmpty) {
      showCustomSnackBarWidget(
          getTranslated('enter_email_or_phone', context), context,
          snackBarType: SnackBarType.warning);
      return;
    }
    if (password.isEmpty) {
      showCustomSnackBarWidget(
          getTranslated('enter_password', context), context,
          snackBarType: SnackBarType.warning);
      return;
    }
    final bool isNumber = NumberCheckerHelper.isNumber(rawInput);
    final String userInput = isNumber
        ? (countryCode == '+20'
            ? EgyptPhoneHelper.toInternational(rawInput)
            : '$countryCode$rawInput')
        : rawInput;
    final status = await authProvider.login(
      userInput,
      password,
      isNumber ? 'phone' : 'email',
      FromPage.login,
      toNavigateScreen: widget.fromPage,
      onLoginSuccess: widget.onLoginSuccess,
    );
    if (!status.isSuccess) return;
    await _persistRememberMe(authProvider,
        isNumber: isNumber, userInput: userInput, password: password);
    _finishLoginNavigation(authProvider);
  }

  Future<void> _persistRememberMe(
    AuthController authProvider, {
    required bool isNumber,
    required String userInput,
    required String password,
  }) async {
    if (authProvider.isActiveRememberMe) {
      authProvider.saveUserEmailAndPassword(UserLogData(
        countryCode: countryCode,
        phoneNumber: isNumber ? userInput : null,
        email: isNumber ? null : userInput,
        password: password,
      ));
    } else {
      await authProvider.clearUserEmailAndPassword();
    }
  }

  void _finishLoginNavigation(AuthController authProvider) {
    final rootContext = Get.context;
    if (widget.fromPage == '/dashboard' &&
        !widget.showBackButton &&
        rootContext != null &&
        rootContext.mounted) {
      if (Navigator.of(rootContext).canPop()) {
        Navigator.of(rootContext).pop();
      }
      final activeTheme = Provider.of<SplashController>(rootContext, listen: false)
          .configModel
          ?.activeTheme;
      if (activeTheme == 'theme_aster') {
        AsterThemeHomeScreen.loadData(false);
      } else {
        HomePage.loadData(false);
      }
    }
    authProvider.navigateToHome(widget.fromPage, widget.onLoginSuccess);
  }

  List<Widget> _buildAlternativeLoginSections(
      BuildContext context, dynamic loginOption) {
    final otpLogin = loginOption?.otpLogin;
    final socialLogin = loginOption?.socialMediaLogin == 1;
    return [
      if (otpLogin == null) _buildRow(context),
      if (otpLogin == 1) ..._buildChildren(context),
      if (socialLogin && otpLogin != 1) _buildOrSignInWithRow(context),
      if (socialLogin) const SizedBox(height: Dimensions.paddingSizeSmall),
      if (socialLogin)
        Center(
          child: SocialLoginWidget(
            fromPage: widget.fromPage,
            onLoginSuccess: widget.onLoginSuccess,
          ),
        ),
      const SizedBox(height: Dimensions.paddingSizeLarge),
    ];
  }

  Future<void> _handleFromLogoutPopInvokedWithResult(bool didPop, BuildContext context) async {
    if (!didPop) {
      if (widget.fromLogout) {
        final authController =
            Provider.of<AuthController>(context, listen: false);
        if (!authController.isLoading) {
          RouterHelper.getDashboardRoute(
              action: RouteAction.pushNamedAndRemoveUntil);
        }
      } else {
        Navigator.pop(context);
      }
    }
    return;
  }

  Selector<AuthController, bool> _buildCustomTextFieldWidgetSelector(AuthController authProvider, BuildContext context) {
    return Selector<AuthController, bool>(
      selector: (context, authProvider) =>
          authProvider
              .isNumberLoginScreenText,
      builder: (_, isNumberLogin, ___) {
        return CustomTextFieldWidget(
          countryDialCode:
              isNumberLogin ? '+20' : null,
          showCodePicker: false,
          onChanged: (String text) => _handleToggleIsNumberLoginScreenTextChanged(text, isNumberLogin, authProvider),
          isShowBorder: true,
          focusNode: _emailNumberFocus,
          nextFocus: _passwordFocus,
          controller: _emailPhoneController,
          inputType: TextInputType.name,
          labelText: getTranslated(
              'email/phone', context),
          required: true,
        );
      },
    );
  }

  void _handleToggleIsNumberLoginScreenTextChanged(String text, bool isNumberLogin, AuthController authProvider) {
    final numberRegExp =
        RegExp(r'^[+]?[0-9]+$');

    if (text.isEmpty &&
        isNumberLogin) {
      authProvider
          .toggleIsNumberLoginScreenText();
    }
    if (text.startsWith(
            numberRegExp) &&
        !isNumberLogin) {
      authProvider
          .toggleIsNumberLoginScreenText();
    }

    final emailRegExp =
        RegExp(r'@');

    if (text.contains(
            emailRegExp) &&
        isNumberLogin) {
      authProvider
          .toggleIsNumberLoginScreenText();
    }
  }

  List<Widget> _buildChildren(BuildContext context) {
    return [
      const SizedBox(
          height: Dimensions
              .paddingSizeDefault),
      _buildSignInWithInkWell(context),
      const SizedBox(
          height:
              Dimensions.paddingSizeLarge),
    ];
  }

  Positioned _buildFromLogoutPositioned(BuildContext context) {
    return Positioned(
    top: Dimensions.paddingSizeThirtyFive,
    left: Provider.of<LocalizationController>(context,
                listen: false)
            .isLtr
        ? Dimensions.paddingSizeLarge
        : null,
    right: Provider.of<LocalizationController>(context,
                listen: false)
            .isLtr
        ? null
        : Dimensions.paddingSizeLarge,
    child: IconButton(
      icon: Icon(Icons.arrow_back_ios,
          size: 20,
          color: Theme.of(context).primaryColor),
      onPressed: () {
        if (widget.fromLogout) {
          RouterHelper.getDashboardRoute(
              action:
                  RouteAction.pushNamedAndRemoveUntil);
        } else {
          Navigator.of(context).pop();
        }
      },
    ));
  }

  Row _buildFromLogoutRow(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const SizedBox(width: 50),
        Container(
          height: 5,
          width: 50,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(
                Dimensions.radiusExtraLarge),
            color: Theme.of(context)
                .disabledColor
                .withValues(alpha: 0.15),
          ),
        ),
        IconButton(
          icon: Container(
              decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Theme.of(context)
                      .disabledColor
                      .withValues(alpha: 0.15)),
              child: Icon(Icons.close_rounded,
                  size: 20,
                  color: Theme.of(context).cardColor)),
          onPressed: () {
            if (widget.fromLogout) {
              RouterHelper.getDashboardRoute(
                  action:
                      RouteAction.pushNamedAndRemoveUntil);
            } else {
              Navigator.of(context).pop();
            }
          },
        )
      ],
    );
  }

  Center _buildSigmaPrimaryLogoCenter(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(
            Dimensions.paddingSizeDefault),
        child: Directionality(
            textDirection:
                TextDirection.ltr,
            child: Image.asset(
              Images.sigmaPrimaryLogo,
              width: 220,
              height: 76,
              fit: BoxFit.contain,
              color: Theme.of(context)
                          .brightness ==
                      Brightness.dark
                  ? Colors.white
                  : null,
              colorBlendMode:
                  Theme.of(context)
                              .brightness ==
                          Brightness.dark
                      ? BlendMode.srcIn
                      : null,
            )),
      ),
    );
  }

  CustomTextFieldWidget _buildPasswordHintCustomTextFieldWidget(BuildContext context) {
    return CustomTextFieldWidget(
      hintText: getTranslated(
          'password_hint', context),
      labelText: getTranslated(
          'password', context),
      isShowBorder: true,
      required: true,
      isPassword: true,
      showLabelText: false,
      focusNode: _passwordFocus,
      controller: _passwordController,
      inputAction: TextInputAction.done,
      prefixIcon: Images.lockSvg,
      prefixColor:
          Theme.of(context).primaryColor,
    );
  }

  Row _buildRememberRow(AuthController authProvider, BuildContext context) {
    return Row(
    mainAxisAlignment:
        MainAxisAlignment.spaceBetween,
    children: [
      InkWell(
        onTap: () => authProvider
            .toggleRememberMe(),
        child: Row(children: [
          _buildDoneContainer(context, authProvider),
          const SizedBox(
              width: Dimensions
                  .paddingSizeSmall),
          Text(
            getTranslated(
                'remember', context)!,
            style: Theme.of(context)
                .textTheme
                .displayMedium!
                .copyWith(
                  fontSize: Dimensions
                      .fontSizeSmall,
                  color:
                      Theme.of(context)
                          .primaryColor,
                ),
          ),
        ]),
      ),
      _buildForgetPasswordInkWell(context),
    ]);
  }

  Container _buildDoneContainer(BuildContext context, AuthController authProvider) {
    return Container(
      width: 18,
      height: 18,
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(
            color: Theme.of(
                    context)
                .primaryColor),
        borderRadius:
            BorderRadius.circular(
                3),
      ),
      child: authProvider
              .isActiveRememberMe
          ? Icon(Icons.done,
              color: Theme.of(
                      context)
                  .primaryColor,
              size: 14)
          : const SizedBox
              .shrink(),
    );
  }

  InkWell _buildForgetPasswordInkWell(BuildContext context) {
    return InkWell(
      onTap: () {
        Navigator.of(context)
            .push(MaterialPageRoute(
          builder: (_) =>
              const ContactUsScreen(
                  isPasswordReset:
                      true),
        ));
      },
      child: Padding(
        padding:
            const EdgeInsets.all(8.0),
        child: Text(
          getTranslated('forget_password', context)!,
          style: Theme.of(context)
              .textTheme
              .displayMedium!
              .copyWith(
                fontSize: Dimensions
                    .fontSizeSmall,
                color:
                    Theme.of(context)
                        .primaryColor,
              ),
        ),
      ),
    );
  }

  Row _buildAuthProviderRow(AuthController authProvider, BuildContext context) {
    return Row(
    crossAxisAlignment:
        CrossAxisAlignment.start,
    children: [
      authProvider.loginErrorMessage!
              .isNotEmpty
          ? CircleAvatar(
              backgroundColor:
                  Theme.of(context)
                      .primaryColor,
              radius: 5)
          : const SizedBox.shrink(),
      const SizedBox(width: 8),
      Expanded(
        child: Text(
          authProvider
                  .loginErrorMessage ??
              "",
          style: Theme.of(context)
              .textTheme
              .displayMedium!
              .copyWith(
                fontSize: Dimensions
                    .fontSizeSmall,
                color: Theme.of(context)
                    .primaryColor,
              ),
        ),
      ),
    ]);
  }

  Center _buildCircularProgressIndicatorCenter(BuildContext context) {
    return Center(
      child:
          CircularProgressIndicator(
        valueColor:
            AlwaysStoppedAnimation<
                    Color>(
                Theme.of(context)
                    .primaryColor),
      ),
    );
  }

  Row _buildRow(BuildContext context) {
    return Row(
      children: [
        Expanded(
            child: Divider(
                color: Theme.of(context)
                    .hintColor)),
        const SizedBox(
            width: Dimensions
                .paddingSizeSmall),
        Text(
          getTranslated('OR', context)!,
          style: Theme.of(context)
              .textTheme
              .displayMedium!
              .copyWith(
                  fontSize: Dimensions
                      .fontSizeDefault,
                  color: Theme.of(context)
                      .hintColor,
                  fontWeight:
                      FontWeight.w400),
        ),
        const SizedBox(
            width: Dimensions
                .paddingSizeSmall),
        Expanded(
            child: Divider(
                color: Theme.of(context)
                    .hintColor)),
      ],
    );
  }

  InkWell _buildSignInWithInkWell(BuildContext context) {
    return InkWell(
      onTap: () =>
          RouterHelper.getOtpLoginRoute(
              toNavigateScreen:
                  widget.fromPage,
              onLoginSuccess:
                  widget.onLoginSuccess),
      child: Row(
          mainAxisAlignment:
              MainAxisAlignment.center,
          children: [
            Text(
              getTranslated(
                  'sign_in_with',
                  context)!,
              style: Theme.of(context)
                  .textTheme
                  .displayMedium!
                  .copyWith(
                    fontSize: Dimensions
                        .fontSizeDefault,
                    color:
                        Theme.of(context)
                            .hintColor,
                  ),
            ),
            const SizedBox(
                width: Dimensions
                    .paddingSizeSmall),
            _buildOtpText(context),
          ]),
    );
  }

  Text _buildOtpText(BuildContext context) {
    return Text(
      getTranslated(
          'otp', context)!,
      style: Theme.of(context)
          .textTheme
          .displaySmall!
          .copyWith(
            fontWeight:
                FontWeight.w500,
            fontSize: Dimensions
                .fontSizeDefault,
            decoration:
                TextDecoration
                    .underline,
            decorationColor:
                Theme.of(context)
                    .primaryColor,
            color:
                Theme.of(context)
                    .primaryColor,
          ),
    );
  }

  Row _buildOrSignInWithRow(BuildContext context) {
    return Row(
      children: [
        Expanded(
            child: Divider(
                color: Theme.of(context)
                    .hintColor)),
        const SizedBox(
            width: Dimensions
                .paddingSizeSmall),
        Text(
          getTranslated('or_sign_in_with',
              context)!,
          style: Theme.of(context)
              .textTheme
              .displayMedium!
              .copyWith(
                  fontSize: Dimensions
                      .fontSizeDefault,
                  color: Theme.of(context)
                      .hintColor,
                  fontWeight:
                      FontWeight.w400),
        ),
        const SizedBox(
            width: Dimensions
                .paddingSizeSmall),
        Expanded(
            child: Divider(
                color: Theme.of(context)
                    .hintColor)),
      ],
    );
  }

  Row _buildCreateAnAccountRow(BuildContext context) {
    return Row(
    mainAxisAlignment:
        MainAxisAlignment.center,
    children: [
      Text(
        getTranslated(
            'create_an_account',
            context)!,
        style: Theme.of(context)
            .textTheme
            .displayMedium!
            .copyWith(
              fontSize: Dimensions
                  .fontSizeDefault,
              color: Theme.of(context)
                  .textTheme
                  .bodyLarge
                  ?.color,
            ),
      ),
      const SizedBox(
          width: Dimensions
              .paddingSizeSmall),
      _buildSignupHereInkWell(context),
    ]);
  }

  InkWell _buildSignupHereInkWell(BuildContext context) {
    return InkWell(
      onTap: () {
        RouterHelper
            .getAuthScreenRoute(
                fromLogout:
                    widget.fromLogout,
                fromPage:
                    widget.fromPage,
                onLoginSuccess: widget
                    .onLoginSuccess);
      },
      child: Text(
        getTranslated(
            'signup_here', context)!,
        style: Theme.of(context)
            .textTheme
            .displaySmall!
            .copyWith(
              fontSize: Dimensions
                  .fontSizeDefault,
              decoration:
                  TextDecoration
                      .underline,
              decorationColor:
                  Theme.of(context)
                      .primaryColor,
              color: Theme.of(context)
                  .primaryColor,
            ),
      ),
    );
  }

  InkWell _buildShowBackButtonInkWell(AuthController authProvider, BuildContext context) {
    return InkWell(
      onTap: () async {
        if (!authProvider.isLoading &&
            widget.showBackButton) {
          await authProvider.getGuestIdUrl();
          RouterHelper
              .getDashboardRoute(
                  page: 'home',
                  action: RouteAction
                      .pushReplacement);
        }
        if (!widget.showBackButton && context.mounted) {
          Navigator.of(context).pop();
        }
      },
      child: _buildContinueAsRichText(context),
    );
  }

  RichText _buildContinueAsRichText(BuildContext context) {
    return RichText(
        text: TextSpan(children: [
      TextSpan(
        text:
            '${getTranslated('continue_as', context)} ',
        style:
            titilliumRegular.copyWith(
          fontSize: Dimensions
              .fontSizeDefault,
          color: Theme.of(context)
              .hintColor,
        ),
      ),
      TextSpan(
        text: getTranslated(
            'guest', context),
        style:
            titilliumRegular.copyWith(
          fontSize: Dimensions
              .fontSizeDefault,
          color: Theme.of(context)
              .primaryColor,
          fontWeight: FontWeight.w600,
        ),
      ),
    ]));
  }
}
