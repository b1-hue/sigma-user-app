import 'package:flutter_sixvalley_ecommerce/features/auth/widgets/condition_check_box_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter_sixvalley_ecommerce/common/basewidget/custom_asset_image_widget.dart';
import 'package:flutter_sixvalley_ecommerce/common/basewidget/custom_button_widget.dart';
import 'package:flutter_sixvalley_ecommerce/common/basewidget/custom_textfield_widget.dart';
import 'package:flutter_sixvalley_ecommerce/common/basewidget/show_custom_snakbar_widget.dart';
import 'package:flutter_sixvalley_ecommerce/features/auth/controllers/auth_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/auth/domain/models/signup_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/auth/domain/models/user_log_data.dart';
import 'package:flutter_sixvalley_ecommerce/features/auth/enums/from_page.dart';
import 'package:flutter_sixvalley_ecommerce/features/splash/controllers/splash_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/splash/domain/models/config_model.dart';
import 'package:flutter_sixvalley_ecommerce/helper/number_checker_helper.dart';
import 'package:flutter_sixvalley_ecommerce/helper/responsive_helper.dart';
import 'package:flutter_sixvalley_ecommerce/localization/language_constrants.dart';
import 'package:flutter_sixvalley_ecommerce/utill/custom_themes.dart';
import 'package:flutter_sixvalley_ecommerce/utill/dimensions.dart';
import 'package:flutter_sixvalley_ecommerce/utill/images.dart';
import 'package:provider/provider.dart';

class OtpRegistrationScreen extends StatefulWidget {
  final String tempToken;
  final String userInput;
  final String? userName;
  final String? toNavigateScreen;
  final VoidCallback? onLoginSuccess;
  const OtpRegistrationScreen(
      {super.key,
      required this.tempToken,
      required this.userInput,
      this.userName,
      this.toNavigateScreen,
      this.onLoginSuccess});

  @override
  State<OtpRegistrationScreen> createState() => _OtpRegistrationScreenState();
}

class _OtpRegistrationScreenState extends State<OtpRegistrationScreen> {
  TextEditingController? _emailController;
  TextEditingController? _nameController;
  TextEditingController? _phoneNumberController;
  String? countryCode;

  @override
  void initState() {
    super.initState();
    _emailController = TextEditingController(
        text: widget.userInput.contains('@') ? widget.userInput : '');
    _nameController = TextEditingController();
    _phoneNumberController = TextEditingController();

    countryCode = '+20';

    if (widget.userName != null && widget.userName!.isNotEmpty) {
      _nameController?.text = widget.userName!;
    }
  }

  @override
  void dispose() {
    _emailController?.dispose();
    _nameController?.dispose();
    _phoneNumberController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final double width = MediaQuery.of(context).size.width;
    final Size size = MediaQuery.of(context).size;

    bool isNumber = widget.userInput.trim().isNotEmpty &&
        NumberCheckerHelper.isNumber(
            widget.userInput.trim().replaceAll('+', ''));
    final configModel =
        Provider.of<SplashController>(context, listen: false).configModel!;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: SizedBox(height: size.height * 0.05),
              ),
              SliverToBoxAdapter(
                child: _buildRegistrationCard(
                    context, width, size, isNumber, configModel),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRegistrationCard(
    BuildContext context,
    double width,
    Size size,
    bool isNumber,
    ConfigModel configModel,
  ) {
    return Center(
      child: Container(
        width: width > 600 ? 400 : width,
        margin: const EdgeInsets.only(top: Dimensions.paddingSizeLarge),
        padding: width > 600
            ? const EdgeInsets.all(Dimensions.paddingSizeDefault)
            : null,
        decoration: _buildCardDecoration(context, width),
        child: Center(
          child: _buildCardColumn(context, size, isNumber, configModel),
        ),
      ),
    );
  }

  BoxDecoration? _buildCardDecoration(BuildContext context, double width) {
    if (width <= 600) return null;
    return BoxDecoration(
      color: Theme.of(context).canvasColor,
      borderRadius: BorderRadius.circular(10),
      boxShadow: [
        BoxShadow(
          color: Theme.of(context)
              .textTheme
              .bodyMedium!
              .color!
              .withValues(alpha: 0.07),
          blurRadius: 30,
          spreadRadius: 0,
          offset: const Offset(0, 10),
        )
      ],
    );
  }

  Widget _buildCardColumn(
    BuildContext context,
    Size size,
    bool isNumber,
    ConfigModel configModel,
  ) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        SizedBox(
          height: ResponsiveHelper.isDesktop(context)
              ? size.height * 0.05
              : size.height * 0.14,
        ),
        _buildSigmaPrimaryLogoDirectionality(),
        const SizedBox(height: 30),
        _buildFormSection(context, isNumber, configModel),
        if (ResponsiveHelper.isDesktop(context))
          SizedBox(height: size.height * 0.05),
      ],
    );
  }

  Widget _buildFormSection(
    BuildContext context,
    bool isNumber,
    ConfigModel configModel,
  ) {
    return Padding(
      padding:
          const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeExtraLarge),
      child: Center(
        child: Column(children: [
          _buildJustOneStepAwayWillHelpMakeYourProfileText(context),
          const SizedBox(height: 30),
          _buildNameCustomTextFieldWidget(context),
          const SizedBox(height: Dimensions.paddingSizeLarge),
          _buildDemoGmailCustomTextFieldWidget2(context),
          if (!isNumber) _buildDemoGmailCustomTextFieldWidget(context),
          const SizedBox(height: Dimensions.paddingSizeLarge),
          //const SizedBox(height: 30),
          const ConditionCheckBox(),
          Consumer<AuthController>(
            builder: (context, authProvider, child) =>
                _buildSubmitButton(context, authProvider, isNumber, configModel),
          ),
        ]),
      ),
    );
  }

  Widget _buildSubmitButton(
    BuildContext context,
    AuthController authProvider,
    bool isNumber,
    ConfigModel configModel,
  ) {
    return CustomButton(
      isLoading: authProvider.isPhoneNumberVerificationButtonLoading,
      buttonText: getTranslated('done', context)!,
      textColor: Theme.of(context).cardColor,
      fontSize: Dimensions.fontSizeDefault,
      onTap: () => _onSubmitTap(context, authProvider, isNumber, configModel),
    );
  }

  void _onSubmitTap(
    BuildContext context,
    AuthController authProvider,
    bool isNumber,
    ConfigModel configModel,
  ) {
    if (!_validateRegistrationInputs(context, authProvider, isNumber)) return;
    final String name = _nameController!.text.trim();
    final String email = _emailController!.text.trim();
    final String phone = _phoneNumberController!.text.trim();

    if (isNumber) {
      _registerWithOtp(context, authProvider, name, email);
    } else {
      _registerWithSocialMedia(context, authProvider, configModel, name, email, phone);
    }
  }

  bool _validateRegistrationInputs(
    BuildContext context,
    AuthController authProvider,
    bool isNumber,
  ) {
    if (!authProvider.isAcceptTerms) {
      showCustomSnackBarWidget(
          getTranslated('you_must_accept_the_terms_and_conditions', context),
          context);
      return false;
    }
    final String email = _emailController!.text.trim();
    final String phone = _phoneNumberController!.text.trim();
    if (_nameController!.text.isEmpty) {
      showCustomSnackBarWidget(
          getTranslated('please_enter_your_name', context), context,
          snackBarType: SnackBarType.warning);
      return false;
    }
    if (email.isEmpty || !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) {
      showCustomSnackBarWidget(
          getTranslated('enter_email_address', context), context);
      return false;
    }
    if (!isNumber && phone.isEmpty) {
      showCustomSnackBarWidget(
          getTranslated('enter_phone_number', context), context,
          snackBarType: SnackBarType.warning);
      return false;
    }
    return true;
  }

  void _registerWithOtp(
    BuildContext context,
    AuthController authProvider,
    String name,
    String email,
  ) {
    authProvider
        .registerWithOtp(name, email: email, phone: widget.userInput)
        .then((value) {
      if (value.isSuccess) {
        if (authProvider.isActiveRememberMe) {
          String userCountryCode =
              NumberCheckerHelper.getCountryCode(widget.userInput)!;
          authProvider.saveUserEmailAndPassword(UserLogData(
            countryCode: userCountryCode,
            phoneNumber: widget.userInput.substring(userCountryCode.length),
            email: email,
            password: null,
          ));
        } else {
          authProvider.clearUserEmailAndPassword();
        }
        if (context.mounted) {
          authProvider.navigateToHome(
              widget.toNavigateScreen, widget.onLoginSuccess);
        }
      }
    });
  }

  void _registerWithSocialMedia(
    BuildContext context,
    AuthController authProvider,
    ConfigModel configModel,
    String name,
    String email,
    String rawPhone,
  ) {
    final String phone = rawPhone.startsWith('+')
        ? rawPhone
        : '+20${rawPhone.startsWith('0') ? rawPhone.substring(1) : rawPhone}';

    authProvider
        .registerWithSocialMedia(name,
            email: email, phone: phone, socialToken: widget.tempToken)
        .then((value) {
      final (responseModel, tempToken) = value;
      if (responseModel.isSuccess && tempToken == null) {
        authProvider.saveUserEmailAndPassword(UserLogData(
          countryCode: '+20',
          phoneNumber: phone,
          email: email,
          password: null,
        ));
        if (context.mounted) {
          authProvider.navigateToHome(
              widget.toNavigateScreen, widget.onLoginSuccess);
        }
      } else if (responseModel.isSuccess && tempToken != null) {
        authProvider.sendVerificationCode(
          configModel,
          SignUpModel(phone: phone),
          type: 'phone',
          fromPage: FromPage.login,
        );
      }
    });
  }

  Directionality _buildSigmaPrimaryLogoDirectionality() {
    return const Directionality(
      textDirection: TextDirection.ltr,
      child: CustomAssetImageWidget(
        Images.sigmaPrimaryLogo,
        width: 230,
        height: 100,
        fit: BoxFit.contain,
      ),
    );
  }

  Text _buildJustOneStepAwayWillHelpMakeYourProfileText(BuildContext context) {
    return Text(
      getTranslated(
          'just_one_step_away_will_help_make_your_profile',
          context)!,
      textAlign: TextAlign.center,
      style: titilliumRegular.copyWith(
        fontSize: Dimensions.fontSizeDefault,
        color: Theme.of(context).hintColor,
      ),
    );
  }

  CustomTextFieldWidget _buildNameCustomTextFieldWidget(BuildContext context) {
    return CustomTextFieldWidget(
      isShowBorder: true,
      controller: _nameController,
      inputType: TextInputType.emailAddress,
      showLabelText: true,
      labelText: getTranslated('name', context)!,
      required: true,
      prefixIcon: Images.userSvg,
      prefixColor: Theme.of(context).primaryColor,
    );
  }

  CustomTextFieldWidget _buildDemoGmailCustomTextFieldWidget2(BuildContext context) {
    return CustomTextFieldWidget(
      //hintText: getTranslated('demo_gmail', context),
      isShowBorder: true,
      hintText: '',
      controller: _emailController,
      inputType: TextInputType.emailAddress,
      labelText: getTranslated('email', context)!,
      prefixIcon: Images.mailIconSvg,
      prefixColor: Theme.of(context).primaryColor,
    );
  }

  CustomTextFieldWidget _buildDemoGmailCustomTextFieldWidget(BuildContext context) {
    return CustomTextFieldWidget(
      showCodePicker: false,
      countryDialCode: '+20',
      //hintText: getTranslated('demo_gmail', context),
      isShowBorder: true,
      hintText: '',
      controller: _phoneNumberController,
      inputType: TextInputType.phone,
      labelText: getTranslated(
          'mobile_number', context)!,
      prefixColor: Theme.of(context).primaryColor,
    );
  }
}
