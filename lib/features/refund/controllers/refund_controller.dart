import 'dart:io';
import 'package:flutter_sixvalley_ecommerce/data/model/api_response.dart';
import 'package:flutter_sixvalley_ecommerce/features/order_details/controllers/order_details_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/refund/domain/models/refund_info_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/refund/domain/models/refund_result_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/refund/domain/services/refund_service_interface.dart';
import 'package:flutter_sixvalley_ecommerce/helper/image_size_checker.dart';
import 'package:flutter_sixvalley_ecommerce/localization/language_constrants.dart';
import 'package:flutter_sixvalley_ecommerce/main.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_sixvalley_ecommerce/common/basewidget/show_custom_snakbar_widget.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';


class RefundController with ChangeNotifier {
  final RefundServiceInterface refundServiceInterface;
  RefundController({required this.refundServiceInterface});

  bool _isLoading = false;
  bool _isRefund = false;
  bool get isRefund => _isRefund;
  bool get isLoading => _isLoading;
  XFile? _imageFile;
  XFile? get imageFile => _imageFile;
  List <XFile?> refundImage = [];
  RefundInfoModel? _refundInfoModel;
  RefundInfoModel? get refundInfoModel => _refundInfoModel;
  RefundResultModel? _refundResultModel;
  RefundResultModel? get refundResultModel => _refundResultModel;


  int? _selectedOrderDetailsId;
  int? get getSelectedOrderDetailsId => _selectedOrderDetailsId;
  int _refundInfoSerial = 0;
  int _refundResultSerial = 0;
  String? _refundError;
  String? get refundError => _refundError;
  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    _refundInfoSerial++;
    _refundResultSerial++;
    super.dispose();
  }

  void _safeNotify() {
    if (!_disposed) notifyListeners();
  }

  bool isRefundRequestedFor(int orderDetailsId) {
    if (_refundInfoModel == null) return false;
    if (_selectedOrderDetailsId == orderDetailsId) {
      return _refundInfoModel?.alreadyRequested ?? false;
    }
    return false;
  }

  void pickRefundImage(bool isRemove) async {
    if (isRemove) {
      _imageFile = null;
      refundImage = [];
    } else {
      final ctx = Get.context;
      if (ctx == null || !ctx.mounted) return;
      final imageFile = await ImageValidationHelper.validateAndPickImage(
        source: ImageSource.gallery,
        context: ctx,
      );

      if (imageFile != null && File(imageFile.path).existsSync()) {
        refundImage.add(imageFile);
      }
    }
    _safeNotify();
  }

  void removeRefundImage(int index) {
    if (index >= 0 && index < refundImage.length) {
      refundImage.removeAt(index);
    }
    _safeNotify();
  }

  Future<http.StreamedResponse> refundRequest(String orderId, int orderDetailsId,
      double? amount, String refundReason) async {
    if (_isLoading) {
      return http.StreamedResponse(const Stream.empty(), 409);
    }
    setSelectedOrderDetailsId(orderDetailsId);
    _isLoading = true;
    _refundError = null;
    _safeNotify();
    try {
      final http.StreamedResponse response = await refundServiceInterface
          .refundRequest(orderDetailsId, amount, refundReason, refundImage);
      if (response.statusCode == 200) {
        _imageFile = null;
        refundImage = [];
        _onRefundSuccess(orderId, orderDetailsId);
      } else {
        _refundError = _fallbackRefundError();
        _showRefundSnack(_refundError!, SnackBarType.error);
      }
      return response;
    } catch (_) {
      _refundError = _fallbackRefundError();
      _showRefundSnack(_refundError!, SnackBarType.error);
      return http.StreamedResponse(const Stream.empty(), 500);
    } finally {
      _isLoading = false;
      _safeNotify();
    }
  }

  void _onRefundSuccess(String orderId, int orderDetailsId) {
    final ctx = Get.context;
    if (ctx != null && ctx.mounted) {
      if (Navigator.canPop(ctx)) Navigator.pop(ctx);
      final msg = getTranslated('successfully_requested_for_refund', ctx) ??
          'Refund requested';
      showCustomSnackBarWidget(msg, ctx, snackBarType: SnackBarType.success);
      Provider.of<OrderDetailsController>(ctx, listen: false)
          .getOrderDetails(orderId.toString());
    }
    getRefundReqInfo(orderDetailsId);
  }

  String _fallbackRefundError() {
    final ctx = Get.context;
    if (ctx != null && ctx.mounted) {
      return getTranslated('something_went_wrong', ctx) ??
          'Something went wrong';
    }
    return 'Something went wrong';
  }

  void _showRefundSnack(String message, SnackBarType type) {
    final ctx = Get.context;
    if (ctx != null && ctx.mounted) {
      showCustomSnackBarWidget(message, ctx, snackBarType: type);
    }
  }

  Future<ApiResponseModel> getRefundReqInfo(int? orderDetailId) async {
    final serial = ++_refundInfoSerial;
    final switching = _selectedOrderDetailsId != orderDetailId;
    setSelectedOrderDetailsId(orderDetailId);
    if (switching) _refundInfoModel = null;
    _isRefund = true;
    _refundError = null;
    _safeNotify();
    try {
      final ApiResponseModel apiResponse =
          await refundServiceInterface.getRefundInfo(orderDetailId);
      if (_disposed || serial != _refundInfoSerial) return apiResponse;
      final res = apiResponse.response;
      if (res != null && res.statusCode == 200 && res.data is Map) {
        _refundInfoModel =
            RefundInfoModel.fromJson(Map<String, dynamic>.from(res.data));
      } else if (res?.statusCode == 202) {
        final msg = res!.data is Map ? res.data['message']?.toString() : null;
        if (msg != null && msg.isNotEmpty) {
          _showRefundSnack(msg, SnackBarType.warning);
        }
        _refundError = msg ?? _fallbackRefundError();
      } else {
        _refundError = _fallbackRefundError();
      }
      return apiResponse;
    } catch (_) {
      if (!_disposed && serial == _refundInfoSerial) {
        _refundError = _fallbackRefundError();
      }
      return ApiResponseModel.withError(_refundError ?? 'Refund info error');
    } finally {
      if (!_disposed && serial == _refundInfoSerial) {
        _isRefund = false;
        _safeNotify();
      }
    }
  }

  Future<ApiResponseModel> getRefundResult(
      BuildContext context, int? orderDetailId) async {
    final serial = ++_refundResultSerial;
    _isLoading = true;
    _refundResultModel = null;
    _refundError = null;
    _safeNotify();
    try {
      final ApiResponseModel apiResponse =
          await refundServiceInterface.getRefundResult(orderDetailId);
      if (_disposed || serial != _refundResultSerial) return apiResponse;
      final res = apiResponse.response;
      if (res != null && res.statusCode == 200 && res.data is Map) {
        _refundResultModel =
            RefundResultModel.fromJson(Map<String, dynamic>.from(res.data));
      } else {
        _refundError = _fallbackRefundError();
      }
      return apiResponse;
    } catch (_) {
      if (!_disposed && serial == _refundResultSerial) {
        _refundError = _fallbackRefundError();
      }
      return ApiResponseModel.withError(_refundError ?? 'Refund result error');
    } finally {
      if (!_disposed && serial == _refundResultSerial) {
        _isLoading = false;
        _safeNotify();
      }
    }
  }

  void setSelectedOrderDetailsId(int? orderDetailsId) {
    _selectedOrderDetailsId = orderDetailsId;
  }

  void removeRefundDetails() {
    _refundResultModel = null;
    _safeNotify();
  }

}
