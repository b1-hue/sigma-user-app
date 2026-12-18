import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_sixvalley_ecommerce/data/model/api_response.dart';
import 'package:flutter_sixvalley_ecommerce/features/product/domain/models/product_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/product_details/controllers/product_details_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/product_details/domain/models/product_details_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/product_details/domain/services/product_details_service_interface.dart';
import 'package:flutter_sixvalley_ecommerce/features/product_details/enums/preview_type.dart';
import 'package:flutter_test/flutter_test.dart';

class _StubContext extends Fake implements BuildContext {}

class _FakeService extends Fake implements ProductDetailsServiceInterface {
  Completer<ApiResponseModel>? getCompleter;
  ApiResponseModel? countResponse;
  ApiResponseModel? linkResponse;

  @override
  Future<dynamic> get(String productID) {
    getCompleter = Completer<ApiResponseModel>();
    return getCompleter!.future;
  }

  @override
  Future<dynamic> getCount(String productID) async =>
      countResponse ?? ApiResponseModel.withError('none');

  @override
  Future<dynamic> getSharableLink(String productID) async =>
      linkResponse ?? ApiResponseModel.withError('none');

  @override
  Future<HttpClientResponse> previewDownload(String url) =>
      throw UnimplementedError();
}

ApiResponseModel _success(Object? data, {int statusCode = 200}) =>
    ApiResponseModel.withSuccess(Response(
      requestOptions: RequestOptions(path: '/product'),
      statusCode: statusCode,
      data: data,
    ));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late _FakeService service;
  late ProductDetailsController controller;
  final context = _StubContext();

  setUp(() {
    service = _FakeService();
    controller = ProductDetailsController(
        productDetailsServiceInterface: service);
  });

  tearDown(() => controller.dispose());

  test('initial state defaults match the product details screen contract', () {
    expect(controller.isDetails, isFalse);
    expect(controller.imageSliderIndex, 0);
    expect(controller.quantity, 0);
    expect(controller.variantIndex, isNull);
    expect(controller.variationIndex, isNull);
    expect(controller.orderCount, isNull);
    expect(controller.wishCount, isNull);
    expect(controller.sharableLink, isNull);
    expect(controller.productDetailsModel, isNull);
    expect(controller.digitalVariationIndex, 0);
    expect(controller.digitalVariationSubindex, 0);
    expect(controller.isDownloadLoading, isFalse);
    expect(controller.isReviewSelected, isFalse);
  });

  test('getFileType maps every supported preview extension and defaults to others',
      () {
    expect(controller.getFileType('a/b/report.pdf'), PreviewType.pdf);
    expect(controller.getFileType('a/b/photo.jpg'), PreviewType.image);
    expect(controller.getFileType('a/b/photo.jpeg'), PreviewType.image);
    expect(controller.getFileType('a/b/photo.png'), PreviewType.image);
    for (final ext in ['mp4', 'mkv', 'avi', 'flv', 'mov', 'wmv', 'webm']) {
      expect(controller.getFileType('file.$ext'), PreviewType.video,
          reason: ext);
    }
    for (final ext in ['mp3', 'wav', 'aac', 'wma', 'amr']) {
      expect(controller.getFileType('file.$ext'), PreviewType.audio,
          reason: ext);
    }
    expect(controller.getFileType('file.zip'), PreviewType.others);
    expect(controller.getFileType(''), PreviewType.others);
    expect(controller.getFileType('FILE.PDF'), PreviewType.others);
  });

  test('getFileExtension keeps the last extension with dot', () {
    expect(controller.getFileExtension('report.pdf'), '.pdf');
    expect(controller.getFileExtension('archive.tar.gz'), '.gz');
    expect(controller.getFileExtension('noextension'), '');
    expect(controller.getFileExtension(''), '');
  });

  test('isValidYouTubeUrl accepts youtube.com and youtu.be links only', () {
    expect(
        controller.isValidYouTubeUrl(
            'https://www.youtube.com/watch?v=dQw4w9WgXcQ'),
        isTrue);
    expect(controller.isValidYouTubeUrl('http://youtu.be/dQw4w9WgXcQ'), isTrue);
    expect(controller.isValidYouTubeUrl('https://youtube.com/embed/dQw4w9WgXcQ'),
        isTrue);
    expect(controller.isValidYouTubeUrl('https://example.com/watch?v=dQw4w9WgXcQ'),
        isFalse);
    expect(controller.isValidYouTubeUrl('https://youtu.be/short'), isFalse);
    expect(controller.isValidYouTubeUrl('not a url'), isFalse);
  });

  test('initData and selection setters update indexes, quantity and notifications',
      () {
    var notifications = 0;
    controller.addListener(() => notifications++);
    final product = ProductDetailsModel(choiceOptions: [
      ChoiceOptions(name: 'choice_1', title: 'Size', options: const ['L']),
      ChoiceOptions(name: 'choice_2', title: 'Color', options: const ['Red']),
    ]);

    controller.initData(product, 5, context);
    expect(controller.variantIndex, 0);
    expect(controller.quantity, 5);
    // One entry per option plus the initial leading option.
    expect(controller.variationIndex, [0, 0, 0]);
    expect(notifications, 0);

    controller.setImageSliderSelectedIndex(2, isUpdate: false);
    expect(controller.imageSliderIndex, 2);
    expect(notifications, 0);
    controller.setImageSliderSelectedIndex(3);
    expect(controller.imageSliderIndex, 3);
    expect(notifications, 1);

    controller.setQuantity(9, isUpdate: false);
    expect(controller.quantity, 9);
    expect(notifications, 1);
    controller.setQuantity(10);
    expect(controller.quantity, 10);
    expect(notifications, 2);

    controller.setCartVariantIndex(4, 1, context);
    expect(controller.variantIndex, 1);
    expect(controller.quantity, 4);
    expect(notifications, 3);

    controller.setCartVariationIndex(6, 1, 2, context);
    expect(controller.variationIndex, [0, 2, 0]);
    expect(controller.quantity, 6);
    expect(notifications, 4);

    controller.setDigitalVariationIndex(3, 1, 2, context);
    expect(controller.quantity, 3);
    expect(controller.digitalVariationIndex, 1);
    expect(controller.digitalVariationSubindex, 2);
    expect(notifications, 5);
    controller.initDigitalVariationIndex();
    expect(controller.digitalVariationIndex, 0);
    expect(controller.digitalVariationSubindex, 0);

    controller.selectReviewSection(true, isUpdate: false);
    expect(controller.isReviewSelected, isTrue);
    expect(notifications, 5);
    controller.selectReviewSection(false);
    expect(controller.isReviewSelected, isFalse);
    expect(notifications, 6);
  });

  test('getProductDetails toggles loading, stores parsed product and notifies listeners',
      () async {
    final productJson = Map<String, dynamic>.from(jsonDecode(
        File('test/fixtures/product_details_without_shipping_cost.json')
            .readAsStringSync()));
    var notifications = 0;
    controller.addListener(() => notifications++);

    final future = controller.getProductDetails(context, '42', 'slug');
    expect(controller.isDetails, isTrue);
    service.getCompleter!.complete(_success(productJson));
    await future;

    expect(controller.isDetails, isFalse);
    expect(controller.productDetailsModel?.id, productJson['id']);
    expect(controller.productDetailsModel?.unitPrice, 100);
    expect(notifications, 1);
  });

  test('getCount stores counts on 200 and keeps previous values otherwise', () async {
    service.countResponse = _success({'order_count': 12, 'wishlist_count': 4});
    var notifications = 0;
    controller.addListener(() => notifications++);
    controller.getCount('42', context);
    await Future<void>.delayed(Duration.zero);
    expect(controller.orderCount, 12);
    expect(controller.wishCount, 4);
    expect(notifications, 1);

    service.countResponse = _success(null, statusCode: 500);
    controller.getCount('42', context);
    await Future<void>.delayed(Duration.zero);
    expect(controller.orderCount, 12);
    expect(controller.wishCount, 4);
    expect(notifications, 2);
  });

  test('getSharableLink stores link on 200 and removePrevLink clears it', () async {
    service.linkResponse = _success('https://example.test/product/42');
    controller.getSharableLink('42', context);
    await Future<void>.delayed(Duration.zero);
    expect(controller.sharableLink, 'https://example.test/product/42');

    service.linkResponse = _success(null, statusCode: 500);
    controller.getSharableLink('42', context);
    await Future<void>.delayed(Duration.zero);
    expect(controller.sharableLink, 'https://example.test/product/42');

    controller.removePrevLink();
    expect(controller.sharableLink, isNull);
  });

  test('updateProductRestock marks model and records non-empty variant keys',
      () async {
    controller.updateProductRestock(variantKey: 'ignored');
    expect(controller.productDetailsModel, isNull);

    final productJson = Map<String, dynamic>.from(jsonDecode(
        File('test/fixtures/product_details_without_shipping_cost.json')
            .readAsStringSync()));
    final future = controller.getProductDetails(context, '42', 'slug');
    service.getCompleter!.complete(_success(productJson));
    await future;
    final model = controller.productDetailsModel!;
    model.restockRequestedList = [];
    model.isRestockRequested = 0;

    controller.updateProductRestock(variantKey: 'v1');
    expect(model.isRestockRequested, 1);
    expect(model.restockRequestedList, ['v1']);

    controller.updateProductRestock(variantKey: '');
    expect(model.restockRequestedList, ['v1']);
  });
}
