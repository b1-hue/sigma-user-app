import 'package:flutter_sixvalley_ecommerce/data/session_token_store.dart';
import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_sixvalley_ecommerce/data/datasource/remote/dio/dio_client.dart';
import 'package:flutter_sixvalley_ecommerce/data/datasource/remote/exception/api_error_handler.dart';
import 'package:flutter_sixvalley_ecommerce/data/model/api_response.dart';
import 'package:flutter_sixvalley_ecommerce/features/auth/controllers/auth_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/auth/domain/repositories/auth_repository_interface.dart';
import 'package:flutter_sixvalley_ecommerce/main.dart';
import 'package:flutter_sixvalley_ecommerce/utill/app_constants.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';


class AuthRepository implements AuthRepoInterface{
  final DioClient? dioClient;
  final SharedPreferences? sharedPreferences;
  AuthRepository({required this.dioClient, required this.sharedPreferences});


  @override
  Future<ApiResponseModel> socialLogin(Map<String, dynamic>  socialLogin) async {
    try {
      Response response = await dioClient!.post(AppConstants.socialLoginUri, data: socialLogin);
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }



  @override
  Future<ApiResponseModel> registration(Map<String, dynamic> register) async {
    try {
      Response response = await dioClient!.post(AppConstants.registrationUri, data: register);
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<ApiResponseModel> getRegistrationPolicies() async {
    try {
      final response = await dioClient!.get(AppConstants.registrationPoliciesUri);
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<ApiResponseModel> login(String? userInput, String? password, String? type) async {
    try {
      Response response = await dioClient!.post(AppConstants.loginUri,
        data: {"email_or_phone": userInput, "password": password, "type": type},
      );
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<ApiResponseModel> verifyProfileInfo(String userInput, String token, String type) async {
    try {
      Response response = await dioClient!.post(
          AppConstants.verifyProfileInfo, data: {"email_or_phone": userInput, "token": token, "type": type});
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<ApiResponseModel> firebaseAuthTokenStore(String userInput, String token) async {
    try {
      Response response = await dioClient!.post(
          AppConstants.firebaseAuthTokenStore, data: {"identity": userInput, "token": token});
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<ApiResponseModel> logout() async {
    try {Response response = await dioClient!.get(AppConstants.logOut);
    return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<ApiResponseModel> updateDeviceToken() async {
    try {
      String? deviceToken = await _getDeviceToken();
      FirebaseMessaging.instance.subscribeToTopic(AppConstants.topic);
      FirebaseMessaging.instance.subscribeToTopic(AppConstants.demoTopic);
      Response response = await dioClient!.post(
        AppConstants.tokenUri,
        data: {"_method": "put", 'guest_id' : Provider.of<AuthController>(Get.context!, listen: false).getGuestToken(),
          "cm_firebase_token": deviceToken},
      );
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  Future<String?> _getDeviceToken() async {
    String? deviceToken;
    if(Platform.isIOS) {
      deviceToken = await FirebaseMessaging.instance.getToken();
    }else {
      deviceToken = await FirebaseMessaging.instance.getToken();
    }
    return deviceToken;
  }


  @override
  Future<void> saveUserToken(String token) async {
    final store = SessionTokenStore.of(sharedPreferences!);
    await store.save(token, publish: (value) => dioClient!.updateHeader(value, null));
  }

  @override
  Future<ApiResponseModel> setLanguageCode(String languageCode) async {
    try {
      final response = await dioClient!.post(AppConstants.setCurrentLanguage,
          data: {'current_language' : languageCode, '_method' : 'put'});
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  String getUserToken() {
    return SessionTokenStore.of(sharedPreferences!).current ?? "";
  }

  @override
  Future<void> saveGuestId(String guestId) async {
    try {
      await sharedPreferences!.setString(AppConstants.guestId, guestId);
    } catch (e) {
      rethrow;
    }
  }

  @override
  String? getGuestIdToken() {
    return sharedPreferences!.getString(AppConstants.guestId) ?? "1";
  }

  @override
  String? getGuestOrderToken() {
    return sharedPreferences!.getString(AppConstants.guestOrderToken);
  }

  @override
  Future<void> saveGuestOrderToken(String? token) async {
    if (token == null || token.isEmpty) {
      await sharedPreferences!.remove(AppConstants.guestOrderToken);
    } else {
      await sharedPreferences!.setString(AppConstants.guestOrderToken, token);
    }
  }

  @override
  bool isGuestIdExist() {
    return sharedPreferences!.containsKey(AppConstants.guestId);
  }

  @override
  Future<bool> clearGuestId() async {
    await sharedPreferences!.remove(AppConstants.guestId);
    await sharedPreferences!.remove(AppConstants.guestOrderToken);
    await sharedPreferences!.remove(AppConstants.guestCartId);
    return true;
  }



  @override
  bool isLoggedIn() {
    final token = getUserToken().trim();
    return token.isNotEmpty && token != 'null';
  }

  @override
  Future<bool> clearSharedData() async {
    await SessionTokenStore.of(sharedPreferences!).clear(
      revoke: () => dioClient?.updateHeader('', null),
    );
    return clearGuestId();
  }


  @override
  Future<ApiResponseModel> sendOtpToEmail(String email, String temporaryToken) async {
    try {
      Response response = await dioClient!.post(AppConstants.sendOtpToEmail,
          data: {"email": email, "temporary_token" : temporaryToken});
        return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<ApiResponseModel> resendEmailOtp(String email, String temporaryToken) async {
    try {
      Response response = await dioClient!.post(AppConstants.resendEmailOtpUri,
          data: {"email": email, "temporary_token" : temporaryToken});
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<ApiResponseModel> verifyEmail(String email, String token, String tempToken) async {
    try {
      Response response = await dioClient!.post(AppConstants.verifyEmailUri, data: {"email": email, "token": token,});
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }



  @override
  Future<ApiResponseModel> sendOtpToPhone(String phone, String temporaryToken) async {
    try {
      Response response = await dioClient!.post(AppConstants.sendOtpToPhone,
          data: {"phone": phone, "temporary_token" :temporaryToken});
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<ApiResponseModel> resendPhoneOtp(String phone, String temporaryToken) async {
    try {
      Response response = await dioClient!.post(
          AppConstants.resendPhoneOtpUri,
          data: {"phone": phone, "temporary_token" :temporaryToken});
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<ApiResponseModel> verifyPhone(String phone, String token, String otp) async {
    try {
      Response response = await dioClient!.post(
          AppConstants.verifyPhoneUri, data: {"phone": phone.trim(), "token": otp});
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<ApiResponseModel> verifyOtp(String identity, String otp) async {
    try {
      Response response = await dioClient!.post(
          AppConstants.verifyOtpUri, data: {"phone": identity, "token": otp});
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<ApiResponseModel> resetPassword(String identity, String otp ,String password, String confirmPassword) async {
    try {
      Response response = await dioClient!.post(
          AppConstants.resetPasswordUri, data: {"_method" : "put", "identity": identity.trim(), "otp": otp,"password": password, "confirm_password":confirmPassword});
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<ApiResponseModel> firebaseAuthVerify({required String phoneNumber, required String session, required String otp, required bool isForgetPassword}) async {
    try {
      Response response = await dioClient!.post(
        AppConstants.firebaseAuthVerify,
        data: {
          'sessionInfo' : session,
          'phoneNumber' : phoneNumber,
          'code' : otp,
          'is_reset_token' : isForgetPassword ? 1 : 0,
        },
      );
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<ApiResponseModel> registerWithOtp(String name, {String? email, required String phone}) async {

    try {
      Response response = await dioClient!.post(
        AppConstants.registerWithOtp,
        data: {"name": name, "email": email, "phone": phone, "terms_accepted": true},
      );
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }


  @override
  Future<ApiResponseModel> registerWithSocialMedia(String name, {required String email,String? phone, String? socialToken}) async {
    try {
      Response response = await dioClient!.post(
        AppConstants.registerWithSocialMedia,
        data: {"name": name, "email": email, "phone": phone, "terms_accepted": true, "social_token": socialToken},
      );
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }


  @override
  Future<ApiResponseModel> existingAccountCheck({required String email, required int userResponse, required String medium}) async {
    try {
      Response response = await dioClient!.post(
        AppConstants.existingAccountCheck,
        data: {"email": email, "user_response": userResponse, "medium": medium},
      );
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }




  static const _storage = FlutterSecureStorage();
  static const _remembered = 'customer_login_remembered';
  String _loginData = '';

  Future<void> _pendingLoginChange = Future<void>.value();

  Future<T> _serializeLogin<T>(Future<T> Function() action) async {
    final previous = _pendingLoginChange;
    final done = Completer<void>();
    _pendingLoginChange = done.future;
    try {
      await previous;
      return await action();
    } finally {
      done.complete();
    }
  }

  String _validatedLogin(String raw) {
    final data = jsonDecode(raw);
    const fields = ['country_code', 'phone_number', 'email', 'password'];
    if (data is! Map<String, dynamic> ||
        fields.any((key) => data[key] != null && data[key] is! String)) {
      throw const FormatException('Invalid saved login');
    }
    return raw;
  }

  Future<void> restoreRememberedLogin() => _serializeLogin(() async {
    _loginData = '';
    try {
      await _restoreLogin();
    } on PlatformException {
      debugPrint('Secure storage unavailable for remembered login');
    } finally {
      await _removeLegacyLogin();
    }
  });

  Future<void> _restoreLogin() async {
    final preferences = sharedPreferences!;
    final legacy = preferences.get(AppConstants.userLogData);
    try {
      if (legacy != null) {
        if (legacy is! String) throw const FormatException('Invalid login');
        await _saveLogin(legacy);
      } else if (preferences.get(_remembered) == true) {
        final record = await _storage.read(key: AppConstants.userLogData);
        if (record == null) throw const FormatException('Missing login');
        _loginData = _validatedLogin(record);
      }
    } on FormatException {
      debugPrint('Discarded malformed saved login');
      if (!await _clearLogin()) throw StateError('Could not forget login');
    }
  }
  Future<void> _removeLegacyLogin() async {
    final preferences = sharedPreferences!;
    for (final key in [AppConstants.userLogData, AppConstants.userPassword,
      AppConstants.userEmail]) {
      if (preferences.containsKey(key) && !await preferences.remove(key)) {
        throw StateError('Could not clear legacy login data');
      }
    }
  }

  @override
  Future<void> saveUserEmailAndPassword(String userData) =>
      _serializeLogin(() => _saveLogin(userData));

  Future<void> _saveLogin(String userData) async {
    _validatedLogin(userData);
    await _storage.write(key: AppConstants.userLogData, value: userData);
    if (!await sharedPreferences!.setBool(_remembered, true)) {
      await _storage.delete(key: AppConstants.userLogData);
      throw StateError('Could not remember login');
    }
    _loginData = userData;
    await _removeLegacyLogin();
  }

  @override
  String getUserEmail() => _loginData;

  @override
  String getUserPassword() => '';

  @override
  Future<bool> clearUserEmailAndPassword() => _serializeLogin(_clearLogin);

  Future<bool> _clearLogin() async {
    _loginData = '';
    final preferences = sharedPreferences!;
    final hadRecord = preferences.get(_remembered) == true;
    await _removeLegacyLogin();
    if (!hadRecord) return true;
    await _storage.delete(key: AppConstants.userLogData);
    return preferences.remove(_remembered);
  }

  @override
  Future<ApiResponseModel> forgetPassword(String identity,  String type) async {

    try {
      Response response = await dioClient!.post(AppConstants.forgetPasswordUri, data: {"email_or_phone": identity, "type" : type});

      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<ApiResponseModel> verifyToken(String email, String token) async {
    try {
      Response response = await dioClient!.post(AppConstants.verifyTokenUri, data: {"email_or_phone": email, "reset_token": token});
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<ApiResponseModel> getGuestId() async {
    try {
      final response = await dioClient!.get(AppConstants.getGuestIdUri);
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<ApiResponseModel> checkEmail(String email) async {
    try {
      Response response = await dioClient!.post(AppConstants.checkEmailUri, data: {"email": email});
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }


  @override
  Future<ApiResponseModel> checkPhone(String phone) async {
    try {
      Response response = await dioClient!.post(AppConstants.baseUrl + AppConstants.checkPhoneUri + phone, data: {"phone" : phone});
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<void> setAppleLoginEmail(String email) async {
    try {
      await sharedPreferences!.setString(AppConstants.appleLoginEmail, email);
    } catch (e) {
      rethrow;
    }
  }

  @override
  String getAppleLoginEmail() {
    return sharedPreferences!.getString(AppConstants.appleLoginEmail) ?? "";
  }

  @override
  Future<void> saveGuestCartId(String guestId) async {
    try {
      await sharedPreferences!.setString(AppConstants.guestCartId, guestId);
    } catch (e) {
      rethrow;
    }
  }


  @override
  String? getGuestCartId() {
    return sharedPreferences!.getString(AppConstants.guestCartId) ?? "-1";
  }


  @override
  Future getList({int? offset}) {
    // TODO: implement getList
    throw UnimplementedError();
  }

  @override
  Future add(value) {
    // TODO: implement add
    throw UnimplementedError();
  }

  @override
  Future delete(int id) {
    // TODO: implement delete
    throw UnimplementedError();
  }

  @override
  Future get(String id) {
    // TODO: implement get
    throw UnimplementedError();
  }

  @override
  Future update(Map<String, dynamic> body, int id) {
    // TODO: implement update
    throw UnimplementedError();
  }

}
