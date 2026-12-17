import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_sixvalley_ecommerce/data/model/api_response.dart';
import 'package:flutter_sixvalley_ecommerce/features/deal/controllers/flash_deal_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/deal/domain/services/flash_deal_service_interface.dart';
import 'package:flutter_sixvalley_ecommerce/main.dart';

class _FakeFlashDealService implements FlashDealServiceInterface {
  ApiResponseModel flashDealResponse;
  ApiResponseModel productsResponse;
  int flashDealCalls = 0;
  final List<String> productCalls = [];

  _FakeFlashDealService({
    required this.flashDealResponse,
    required this.productsResponse,
  });

  @override
  Future<ApiResponseModel> getFlashDeal() async {
    flashDealCalls++;
    return flashDealResponse;
  }

  @override
  Future<ApiResponseModel> get(String productID) async {
    productCalls.add(productID);
    return productsResponse;
  }
}

Response<dynamic> _okResponse(String path, dynamic data) {
  return Response<dynamic>(
    requestOptions: RequestOptions(path: path),
    statusCode: 200,
    data: data,
    headers: Headers.fromMap({
      'content-type': ['application/json'],
    }),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory tempDir;

  setUpAll(() {
    tempDir = Directory.systemTemp.createTempSync('sigma_flash_deal_test_');
    const pathChannel = MethodChannel('plugins.flutter.io/path_provider');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(pathChannel, (call) async => tempDir.path);
  });

  setUp(() async {
    await database.clearCacheResponses();
  });

  tearDownAll(() async {
    await database.clearCacheResponses();
    await database.close();
    if (tempDir.existsSync()) {
      tempDir.deleteSync(recursive: true);
    }
  });

  test('loads remote flash deal, products, caches them, and updates index',
      () async {
    final service = _FakeFlashDealService(
      flashDealResponse: ApiResponseModel.withSuccess(
        _okResponse('/flash-deals', {
          'id': 7,
          'title': 'Summer Deal',
          'end_date': '2030-01-10',
        }),
      ),
      productsResponse: ApiResponseModel.withSuccess(
        _okResponse('/flash-deals/products/7', [
          {'id': 101, 'name': 'Stethoscope'},
          {'id': 102, 'name': 'Glucometer'},
        ]),
      ),
    );

    final controller = FlashDealController(flashDealServiceInterface: service);
    addTearDown(controller.dispose);

    await controller.getFlashDealList(false, true);

    expect(service.flashDealCalls, 1);
    expect(service.productCalls, ['7']);
    expect(controller.flashDeal?.id, 7);
    expect(controller.flashDeal?.title, 'Summer Deal');
    expect(controller.flashDealList, hasLength(2));
    expect(controller.flashDealList.first.name, 'Stethoscope');
    expect(controller.currentIndex, 0);
    expect(controller.duration, isNotNull);

    controller.setCurrentIndex(1);
    expect(controller.currentIndex, 1);

    // Second controller reads cached deal & products and skips remote when reload == false
    final cachedService = _FakeFlashDealService(
      flashDealResponse: ApiResponseModel.withError('should not be called'),
      productsResponse: ApiResponseModel.withError('should not be called'),
    );
    final cachedController =
        FlashDealController(flashDealServiceInterface: cachedService);
    addTearDown(cachedController.dispose);

    await cachedController.getFlashDealList(false, false);

    expect(cachedService.flashDealCalls, 0);
    expect(cachedController.flashDeal?.id, 7);
    expect(cachedController.flashDealList, hasLength(2));
    expect(cachedController.currentIndex, 0);
  });

  test('reload=true updates existing cache rows with fresh remote data',
      () async {
    final service = _FakeFlashDealService(
      flashDealResponse: ApiResponseModel.withSuccess(
        _okResponse('/flash-deals', {
          'id': 1,
          'title': 'Initial Deal',
          'end_date': '2030-02-01',
        }),
      ),
      productsResponse: ApiResponseModel.withSuccess(
        _okResponse('/flash-deals/products/1', [
          {'id': 201, 'name': 'Mask'},
        ]),
      ),
    );
    final controller = FlashDealController(flashDealServiceInterface: service);
    addTearDown(controller.dispose);

    await controller.getFlashDealList(false, true);
    expect(controller.flashDeal?.title, 'Initial Deal');

    service.flashDealResponse = ApiResponseModel.withSuccess(
      _okResponse('/flash-deals', {
        'id': 2,
        'title': 'Updated Deal',
        'end_date': '2030-03-01',
      }),
    );
    service.productsResponse = ApiResponseModel.withSuccess(
      _okResponse('/flash-deals/products/2', [
        {'id': 202, 'name': 'Syringe'},
      ]),
    );

    await controller.getFlashDealList(true, true);

    expect(service.flashDealCalls, 2);
    expect(service.productCalls, ['1', '2']);
    expect(controller.flashDeal?.id, 2);
    expect(controller.flashDeal?.title, 'Updated Deal');
    expect(controller.flashDealList.single.name, 'Syringe');
  });

  test('handles null flash deal id and error responses without throwing',
      () async {
    final service = _FakeFlashDealService(
      flashDealResponse: ApiResponseModel.withSuccess(
        _okResponse('/flash-deals', {'title': 'Empty'}),
      ),
      productsResponse: ApiResponseModel.withError('unused'),
    );
    final controller = FlashDealController(flashDealServiceInterface: service);
    addTearDown(controller.dispose);

    int notifications = 0;
    controller.addListener(() => notifications++);

    await controller.getFlashDealList(false, true);

    expect(controller.flashDeal?.id, isNull);
    expect(service.productCalls, isEmpty);
    expect(notifications, 1);

    service.flashDealResponse = ApiResponseModel.withError('network error');
    await controller.getFlashDealList(true, true);
    expect(controller.flashDealList, isEmpty);
  });

  test('dispose cancels periodic countdown timer without notifying after dispose',
      () async {
    final service = _FakeFlashDealService(
      flashDealResponse: ApiResponseModel.withSuccess(
        _okResponse('/flash-deals', {
          'id': 9,
          'title': 'Timer Deal',
          'end_date': '2030-05-01',
        }),
      ),
      productsResponse: ApiResponseModel.withSuccess(
        _okResponse('/flash-deals/products/9', [
          {'id': 301, 'name': 'Thermometer'},
        ]),
      ),
    );
    final controller = FlashDealController(flashDealServiceInterface: service);
    await controller.getFlashDealList(false, true);
    controller.dispose();

    // Wait past one timer tick (1 second); an uncancelled timer throws FlutterError.
    await Future<void>.delayed(const Duration(milliseconds: 1200));
  });
}
