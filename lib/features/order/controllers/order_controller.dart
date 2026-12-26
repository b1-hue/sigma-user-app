
import 'package:flutter_sixvalley_ecommerce/data/model/api_response.dart';
import 'package:flutter_sixvalley_ecommerce/features/order/domain/models/order_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/order/domain/services/order_service_interface.dart';
import 'package:flutter_sixvalley_ecommerce/helper/api_checker.dart';
import 'dart:async';
import 'package:flutter/material.dart';



class OrderController with ChangeNotifier {
  final OrderServiceInterface orderServiceInterface;
  OrderController({required this.orderServiceInterface});

  bool _isLoading = false;
  bool get isLoading => _isLoading;


  OrderModel? orderModel;
  OrderModel? deliveredOrderModel;
  int _listGeneration = 0;
  int _reorderGeneration = 0;

  Future<void> getOrderList(int offset, String status,
      {String? type, bool refresh = false}) async {
    final reorder = type == 'reorder';
    if (offset == 1) {
      if (reorder) {
        _reorderGeneration++;
        deliveredOrderModel = null;
      } else {
        _listGeneration++;
        orderModel = null;
      }
      if (refresh) notifyListeners();
    }
    final generation = reorder ? _reorderGeneration : _listGeneration;
    final ApiResponseModel result =
        await orderServiceInterface.getOrderList(offset, status, type: type);
    if (generation != (reorder ? _reorderGeneration : _listGeneration)) return;
    if (result.response?.statusCode == 200) {
      final page = OrderModel.fromJson(result.response.data);
      if (offset == 1) {
        if (reorder) {
          deliveredOrderModel = page;
        } else {
          orderModel = page;
        }
      } else {
        _appendPage(reorder ? deliveredOrderModel : orderModel, page, offset);
      }
    } else {
      ApiChecker.checkApi(result);
    }
    notifyListeners();
  }

  void _appendPage(OrderModel? current, OrderModel page, int offset) {
    if (current == null || page.orders == null) return;
    final previous = int.tryParse(current.offset.toString());
    if (previous != null && offset != previous + 1) return;
    final orders = current.orders ??= [];
    final seen = orders.map((order) => order.id).whereType<int>().toSet();
    for (final order in page.orders!) {
      final id = order.id;
      if (id == null || seen.add(id)) orders.add(order);
    }
    current.offset = page.offset;
    current.totalSize = page.totalSize;
  }

  int _orderTypeIndex = 0;
  int get orderTypeIndex => _orderTypeIndex;

  String selectedType = 'ongoing';
  void setIndex(int index, {bool notify = true}) {
    _orderTypeIndex = index;
    if(_orderTypeIndex == 0){
      selectedType = 'ongoing';
      getOrderList(1, 'ongoing');
    }else if(_orderTypeIndex == 1){
      selectedType = 'past';
      getOrderList(1, 'past');
    } else {
      _listGeneration++;
    }
    if(notify) {
      notifyListeners();
    }
  }


  Future<ApiResponseModel> cancelOrder(BuildContext context, int? orderId) async {
    _isLoading = true;
    try {
      final ApiResponseModel result = await orderServiceInterface.cancelOrder(orderId);
      if (result.response?.statusCode != 200) ApiChecker.checkApi(result);
      return result;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void resetOrderList({bool isUpdate = true}) {
    _listGeneration++;
    _reorderGeneration++;
    orderModel = null;
    deliveredOrderModel = null;

    if(isUpdate){
      notifyListeners();
    }
  }

}
