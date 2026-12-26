import 'dart:io';
import 'package:flutter_sixvalley_ecommerce/data/datasource/remote/dio/dio_client.dart';
import 'package:flutter_sixvalley_ecommerce/data/datasource/remote/exception/api_error_handler.dart';
import 'package:flutter_sixvalley_ecommerce/data/model/api_response.dart';
import 'package:flutter_sixvalley_ecommerce/features/profile/domain/models/profile_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/profile/domain/repositories/profile_repository_interface.dart';
import 'package:flutter_sixvalley_ecommerce/utill/app_constants.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;

class ProfileRepository implements ProfileRepositoryInterface {
  final DioClient? dioClient;
  final SharedPreferences? sharedPreferences;
  ProfileRepository({required this.dioClient, required this.sharedPreferences});

  @override
  Future<ApiResponseModel> getProfileInfo() async {
    try {
      final response = await dioClient!.get(AppConstants.customerUri);
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<ApiResponseModel> delete(int customerId) async {
    // Deletion requires the password, reason and final confirmation flow.
    return ApiResponseModel.withError('Account deletion requires confirmation.');
  }

  @override
  Future<http.StreamedResponse> updateProfile(
      ProfileModel userInfoModel, String pass, File? file, String token) async {
    http.MultipartRequest request = _buildUpdateProfileRequest(token);
    if (file != null) {
      request.files.add(http.MultipartFile(
          'image', file.readAsBytes().asStream(), file.lengthSync(),
          filename: file.path.split('/').last));
    }
    request.fields.addAll(_buildUpdateProfileFields(userInfoModel, pass));

    http.StreamedResponse response = await request.send();
    return response;
  }

  http.MultipartRequest _buildUpdateProfileRequest(String token) {
    http.MultipartRequest request = http.MultipartRequest('POST',
        Uri.parse('${AppConstants.baseUrl}${AppConstants.updateProfileUri}'));
    request.headers.addAll(<String, String>{
      'Authorization': 'Bearer $token',
      'Accept': 'application/json'
    });
    return request;
  }

  Map<String, String> _buildUpdateProfileFields(
      ProfileModel userInfoModel, String pass) {
    Map<String, String> fields = {};
    if (pass.isEmpty) {
      fields.addAll(<String, String>{
        '_method': 'put',
        'f_name': userInfoModel.fName!,
        'l_name': userInfoModel.lName!,
        'phone': userInfoModel.phone!,
        'email': userInfoModel.email!
      });
    } else {
      fields.addAll(<String, String>{
        '_method': 'put',
        'f_name': userInfoModel.fName!,
        'l_name': userInfoModel.lName!,
        'phone': userInfoModel.phone!,
        'password': pass,
        'email': userInfoModel.email!
      });
    }
    final currentPassword = userInfoModel.currentPassword;
    userInfoModel.currentPassword = null;
    if (pass.isNotEmpty) {
      fields['current_password'] = currentPassword ?? '';
      fields['password_confirmation'] = pass;
    }
    return fields;
  }

  @override
  Future add(value) {
    // TODO: implement add
    throw UnimplementedError();
  }

  @override
  Future get(String id) {
    // TODO: implement get
    throw UnimplementedError();
  }

  @override
  Future getList({int? offset = 1}) {
    // TODO: implement getList
    throw UnimplementedError();
  }

  @override
  Future update(Map<String, dynamic> body, int id) {
    // TODO: implement update
    throw UnimplementedError();
  }
}
