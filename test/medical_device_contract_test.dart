import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_sixvalley_ecommerce/features/address/domain/models/address_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/medical_device/domain/medical_device.dart';
import 'package:flutter_sixvalley_ecommerce/features/order_details/domain/models/order_details_model.dart';

DioException _apiError(Map<String, dynamic> data) {
  final options = RequestOptions(path: '/api/v1/medical-devices/1');
  return DioException(
    requestOptions: options,
    response: Response(
      requestOptions: options,
      statusCode: 422,
      data: data,
    ),
  );
}

void main() {
  test('medical device list, request and page parse active fields', () {
    final device = MedicalDevice.fromJson({
      'id': 7,
      'name': 'Device 7',
      'description': 'Inspection device',
      'specifications': ['Sterile', 'Portable'],
      'price': 1500,
      'report_price': 125.5,
      'condition': 'new',
      'origin': 'DE',
      'image_url': '/images/device.png',
      'images': ['/images/a.png', '/images/b.png'],
    });
    expect(device.id, 7);
    expect(device.name, 'Device 7');
    expect(device.description, 'Inspection device');
    expect(device.specifications, ['Sterile', 'Portable']);
    expect(device.price, 1500);
    expect(device.reportPrice, 125.5);
    expect(device.isNew, isTrue);
    expect(device.origin, 'DE');
    expect(device.imageUrl, '/images/device.png');
    expect(device.images, hasLength(2));

    final request = MedicalDeviceRequest.fromJson({
      'step': 3,
      'via_cart': true,
      'steps': ['طلب', 'دفع', 'تقرير', 'شراء'],
      'conversation_id': 11,
    });
    expect(request.step, 3);
    expect(request.viaCart, isTrue);
    expect(request.steps, hasLength(4));
    expect(request.conversationId, 11);

    final page = MedicalDevicePage.fromJson({
      'device': {
        'id': 7,
        'name': 'Device 7',
        'report_price': 0,
      },
      'signed_in': true,
      'wallet_balance': 300,
      'request': {
        'step': 2,
        'via_cart': false,
        'steps': ['a', 'b']
      },
      'cart_state': 'available',
      'purchase_message': 'جاهز',
    });
    expect(page.device.id, 7);
    expect(page.device.reportPrice, 0);
    expect(page.signedIn, isTrue);
    expect(page.walletBalance, 300);
    expect(page.request!.step, 2);
    expect(page.cartState, 'available');
    expect(page.purchaseMessage, 'جاهز');

    final anonymous = MedicalDevicePage.fromJson({
      'device': {'id': 8, 'name': 'Device 8'},
      'signed_in': false,
    });
    expect(anonymous.walletBalance, isNull);
    expect(anonymous.request, isNull);
    expect(anonymous.cartState, 'unavailable');
    expect(anonymous.purchaseMessage, isEmpty);
    expect(MedicalDeviceRequest.fromJson({}).step, 1);
  });

  test('medical device error messages follow Laravel error envelopes', () {
    expect(
      MedicalDeviceApi.errorText(_apiError({
        'errors': {
          'report_price': ['السعر مطلوب']
        }
      })),
      'السعر مطلوب',
    );
    expect(
      MedicalDeviceApi.errorText(_apiError({
        'errors': [
          {'message': 'الحساب معلق'}
        ]
      })),
      'الحساب معلق',
    );
    expect(
      MedicalDeviceApi.errorText(_apiError({'message': 'غير مصرح'})),
      'غير مصرح',
    );
    expect(
      MedicalDeviceApi.errorText(_apiError({'errors': <dynamic>[]})),
      contains('مشكلة'),
    );
    expect(MedicalDeviceApi.errorText(StateError('boom')), contains('مشكلة'));
  });

  test('order details parse numbers, proof images and edit history safely', () {
    final model = OrderDetailsModel.fromJson({
      'id': 5,
      'order_id': 9,
      'product_id': 3,
      'seller_id': 2,
      'qty': 2,
      'price': '21.50',
      'tax': '1.05',
      'discount': '0.50',
      'tax_model': 'include',
      'delivery_status': 'delivered',
      'payment_status': 'paid',
      'variant': 'blue',
      'refund_request': 0,
      'verification_images': [
        {
          'id': 1,
          'order_id': 9,
          'image': 'proof.png',
          'created_at': '2026-01-01',
        }
      ],
      'latest_edit_history': {
        'id': 4,
        'order_id': 9,
        'order_amount': '100',
        'order_due_amount': '12.5',
        'order_return_amount': '0',
        'order_due_payment_method': 'wallet',
        'order_due_payment_status': 'pending',
        'order_return_payment_status': 'none',
      },
      'bring_change_amount': '3.25',
      'refund_started_at': '2026-01-02',
    });
    expect(model.id, 5);
    expect(model.orderId, 9);
    expect(model.productId, 3);
    expect(model.sellerId, 2);
    expect(model.qty, 2);
    expect(model.price, 21.5);
    expect(model.tax, 1.05);
    expect(model.discount, 0.5);
    expect(model.deliveryStatus, 'delivered');
    expect(model.paymentStatus, 'paid');
    expect(model.variant, 'blue');
    expect(model.refundReq, 0);
    expect(model.verificationImages!.single.image, 'proof.png');
    expect(model.verificationImages!.single.imageFullUrl, isNull);
    expect(model.latestEditHistory!.orderDueAmount, 12.5);
    expect(model.latestEditHistory!.orderDuePaymentMethod, 'wallet');
    expect(model.bringChangeAmount, 3.25);
    expect(model.refundStartedAt, '2026-01-02');
    expect(model.isExpanded, isFalse);
  });

  test('address keeps complete delivery fields across serialization', () {
    final address = AddressModel.fromJson({
      'id': 14,
      'address_type': 'office',
      'contact_person_name': 'Customer',
      'phone': '+201000000123',
      'email': 'c@example.test',
      'state': 'Cairo',
      'city': 'Nasr City',
      'zip': '4450117',
      'country': 'Egypt',
      'district': 'District',
      'area': 'Area',
      'street': 'Street',
      'landmark': 'Landmark',
      'building_number': '12',
      'floor': '3',
      'unit_number': '5',
      'company_details': 'Office details',
      'is_billing': false,
    });
    expect(address.id, 14);
    expect(address.addressType, 'office');
    expect(address.district, 'District');
    expect(address.area, 'Area');
    expect(address.street, 'Street');
    expect(address.landmark, 'Landmark');
    expect(address.buildingNumber, '12');
    expect(address.floor, '3');
    expect(address.unitNumber, '5');
    expect(address.companyDetails, 'Office details');
    expect(address.toJson()['state'], 'Cairo');
    expect(address.toJson()['building_number'], '12');
  });
}
