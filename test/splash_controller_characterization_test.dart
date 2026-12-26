import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_sixvalley_ecommerce/data/local/cache_response.dart';
import 'package:flutter_sixvalley_ecommerce/data/model/api_response.dart';
import 'package:flutter_sixvalley_ecommerce/features/splash/controllers/splash_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/splash/domain/models/config_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/splash/domain/services/splash_service_interface.dart';
import 'package:flutter_sixvalley_ecommerce/main.dart';
import 'package:flutter_sixvalley_ecommerce/utill/app_constants.dart';

class _DummyContext extends Fake implements BuildContext {}

class _FakeSplashService implements SplashServiceInterface {
  ApiResponseModel Function()? onGetConfig;
  ApiResponseModel Function(String type)? onGetBusinessPages;
  String currency = '';
  final List<String> setCurrencyCalls = [];
  final List<String> businessPageTypes = [];
  int getConfigCalls = 0;
  int initSharedDataCalls = 0;
  int disableIntroCalls = 0;
  bool? showIntroValue = true;

  @override
  Future<dynamic> getConfig() async {
    getConfigCalls++;
    return onGetConfig!();
  }

  @override
  Future<dynamic> getBusinessPages(String type) async {
    businessPageTypes.add(type);
    return onGetBusinessPages!(type);
  }

  @override
  void initSharedData() {
    initSharedDataCalls++;
  }

  @override
  String getCurrency() => currency;

  @override
  void setCurrency(String currencyCode) {
    setCurrencyCalls.add(currencyCode);
  }

  @override
  void disableIntro() {
    disableIntroCalls++;
  }

  @override
  bool? showIntro() => showIntroValue;
}

Response<dynamic> _response(String path, dynamic data, {int statusCode = 200}) {
  return Response<dynamic>(
    requestOptions: RequestOptions(path: path),
    statusCode: statusCode,
    data: data,
    headers: Headers.fromMap({
      'content-type': ['application/json'],
    }),
  );
}

ApiResponseModel _success(Map<String, dynamic> data) =>
    ApiResponseModel.withSuccess(_response(AppConstants.configUri, data));

Map<String, dynamic> _configJson({
  String companyName = 'Sigma',
  int systemDefaultCurrency = 1,
  List<Map<String, dynamic>>? currencyList,
  Map<String, dynamic>? maintenanceMode,
  Map<String, dynamic>? baseUrls,
}) =>
    {
      'company_name': companyName,
      'company_phone': '+201000000000',
      'company_email': 'support@sigma.test',
      'system_default_currency': systemDefaultCurrency,
      'unit': <String>[],
      'currency_list': currencyList ??
          [
            {
              'id': 1,
              'name': 'Egyptian Pound',
              'symbol': 'E£',
              'code': 'EGP',
              'status': true,
              'exchange_rate': 1,
            },
            {
              'id': 2,
              'name': 'US Dollar',
              'symbol': r'$',
              'code': 'USD',
              'status': true,
              'exchange_rate': 2,
            },
            {
              'id': 3,
              'name': 'Euro',
              'symbol': '€',
              'code': 'EUR',
              'status': true,
              'exchange_rate': 3,
            },
          ],
      'base_urls': baseUrls ??
          {
            'product_image_url': 'https://cdn.test/product/',
            'product_thumbnail_url': 'https://cdn.test/thumb/',
            'digital_product_url': 'https://cdn.test/digital/',
          },
      'currency_model': 'single_currency',
      'currency_symbol_position': 'left',
      'decimal_point_settings': 2,
      'product_max_unit_price_range': '1500',
      'product_min_unit_price_range': '5',
      'maintenance_mode': maintenanceMode,
    };

Map<String, dynamic> _maintenance({
  int status = 0,
  int customerApp = 0,
  String? duration,
  String? startDate,
}) =>
    {
      'maintenance_status': status,
      'selected_maintenance_system': {'user_app': customerApp},
      'maintenance_messages': {
        'maintenance_message': 'Maintenance',
        'message_body': 'Body',
      },
      if (duration != null || startDate != null)
        'maintenance_type_and_duration': {
          if (duration != null) 'maintenance_duration': duration,
          if (startDate != null) 'start_date': startDate,
        },
    };

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory tempDir;

  setUpAll(() {
    tempDir = Directory.systemTemp.createTempSync('sigma_splash_controller_test_');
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

  Future<void> seedCache(Map<String, dynamic> config) async {
    await database.insertCacheResponse(
      CacheResponseCompanion(
        endPoint: const Value(AppConstants.configUri),
        header: Value(jsonEncode({'content-type': ['application/json']})),
        response: Value(jsonEncode(config)),
      ),
    );
  }

  group('initConfig', () {
    test('remote success parses config, resolves currencies, notifies and caches', () async {
      final service = _FakeSplashService()..currency = 'EUR';
      final data = _configJson(
        companyName: 'Remote Sigma',
        baseUrls: {
          'product_image_url': 'https://cdn.test/p/',
          'product_thumbnail_url': 'https://cdn.test/t/',
        },
      );
      service.onGetConfig = () => _success(data);
      final controller = SplashController(splashServiceInterface: service);
      addTearDown(controller.dispose);
      var notifications = 0;
      controller.addListener(() => notifications++);
      final apiConfigs = <ConfigModel?>[];
      final localConfigs = <ConfigModel?>[];

      final result = await controller.initConfig(
        _DummyContext(),
        localConfigs.add,
        apiConfigs.add,
      );

      expect(result, isTrue);
      expect(service.getConfigCalls, 1);
      expect(controller.isConfigCall, isTrue);
      expect(controller.hasConnection, isTrue);
      expect(notifications, 1);
      expect(localConfigs, isEmpty);
      expect(apiConfigs, hasLength(1));
      expect(apiConfigs.single?.companyName, 'Remote Sigma');
      expect(apiConfigs.single?.hasLocaldb, isFalse);
      expect(apiConfigs.single?.localMaintenanceMode, isFalse);

      expect(controller.configModel?.companyName, 'Remote Sigma');
      expect(controller.baseUrls?.productImageUrl, 'https://cdn.test/p/');
      expect(controller.baseUrls?.productThumbnailUrl, 'https://cdn.test/t/');
      expect(controller.defaultCurrency?.code, 'EGP');
      expect(controller.usdCurrency?.code, 'USD');
      expect(controller.myCurrency?.code, 'EUR');
      expect(controller.currencyIndex, 2);
      expect(controller.configModel?.productMaxUnitPriceRange, 1500.0);
      expect(controller.configModel?.productMinUnitPriceRange, 5.0);
      expect(controller.configModel?.hasLocaldb, isNull);
      expect(controller.configModel?.localMaintenanceMode, isNull);

      final cached = await database.getCacheResponseById(AppConstants.configUri);
      expect(cached, isNotNull);
      expect(cached!.endPoint, AppConstants.configUri);
      expect(jsonDecode(cached.response), data);
    });

    test('empty stored currency falls back to the system default currency', () async {
      final service = _FakeSplashService()..currency = '';
      service.onGetConfig = () => _success(_configJson(companyName: 'Sigma'));
      final controller = SplashController(splashServiceInterface: service);
      addTearDown(controller.dispose);

      final result = await controller.initConfig(_DummyContext(), null, null);

      expect(result, isTrue);
      expect(controller.defaultCurrency?.code, 'EGP');
      expect(controller.myCurrency?.code, 'EGP');
      expect(controller.currencyIndex, 0);
      expect(controller.usdCurrency?.code, 'USD');
    });

    test('cached local config is delivered before remote config and flags are propagated', () async {
      final cachedConfig = _configJson(
        companyName: 'Cached Sigma',
        maintenanceMode: _maintenance(status: 1, customerApp: 1),
      );
      await seedCache(cachedConfig);

      final remoteConfig = _configJson(
        companyName: 'Remote Sigma 2',
        maintenanceMode: _maintenance(status: 0, customerApp: 0),
      );
      final events = <String>[];
      final service = _FakeSplashService()..currency = 'USD';
      service.onGetConfig = () {
        events.add('remote-call');
        return _success(remoteConfig);
      };
      final controller = SplashController(splashServiceInterface: service);
      addTearDown(controller.dispose);
      var notifications = 0;
      controller.addListener(() => notifications++);
      ConfigModel? receivedLocal;
      ConfigModel? receivedRemote;

      final result = await controller.initConfig(
        _DummyContext(),
        (config) {
          events.add('local-cb');
          receivedLocal = config;
        },
        (config) {
          events.add('api-cb');
          receivedRemote = config;
        },
      );

      expect(result, isTrue);
      expect(events, ['local-cb', 'remote-call', 'api-cb']);
      expect(receivedLocal?.companyName, 'Cached Sigma');
      expect(receivedLocal?.maintenanceModeData?.maintenanceStatus, 1);
      expect(receivedRemote?.companyName, 'Remote Sigma 2');
      expect(receivedRemote?.hasLocaldb, isTrue);
      expect(receivedRemote?.localMaintenanceMode, isTrue);
      expect(controller.configModel?.companyName, 'Remote Sigma 2');
      expect(controller.configModel?.hasLocaldb, isNull);
      expect(controller.configModel?.localMaintenanceMode, isNull);
      expect(controller.myCurrency?.code, 'USD');
      expect(controller.currencyIndex, 1);
      expect(notifications, 1);

      final cached = await database.getCacheResponseById(AppConstants.configUri);
      expect(jsonDecode(cached!.response), remoteConfig);
    });

    test('http failure keeps connection flag and reports unsuccessful result', () async {
      final service = _FakeSplashService();
      service.onGetConfig = () => ApiResponseModel.withError(
            'server error',
            responseValue: _response(
              AppConstants.configUri,
              {'message': 'fail'},
              statusCode: 500,
            ),
          );
      final controller = SplashController(splashServiceInterface: service);
      addTearDown(controller.dispose);
      var notifications = 0;
      controller.addListener(() => notifications++);
      final apiConfigs = <ConfigModel?>[];

      final result = await controller.initConfig(
        _DummyContext(),
        null,
        apiConfigs.add,
      );

      expect(result, isFalse);
      expect(controller.isConfigCall, isFalse);
      expect(controller.hasConnection, isTrue);
      expect(controller.configModel, isNull);
      expect(apiConfigs, isEmpty);
      expect(notifications, 1);
    });

    test('network failure marks no connection while keeping cached model', () async {
      await seedCache(_configJson(companyName: 'Cached Sigma'));
      final service = _FakeSplashService();
      service.onGetConfig = () => ApiResponseModel.withError('network down');
      final controller = SplashController(splashServiceInterface: service);
      addTearDown(controller.dispose);
      var notifications = 0;
      controller.addListener(() => notifications++);
      final apiConfigs = <ConfigModel?>[];
      final localConfigs = <ConfigModel?>[];

      final result = await controller.initConfig(
        _DummyContext(),
        localConfigs.add,
        apiConfigs.add,
      );

      expect(result, isFalse);
      expect(controller.hasConnection, isFalse);
      expect(controller.isConfigCall, isFalse);
      expect(controller.configModel?.companyName, 'Cached Sigma');
      expect(localConfigs.single?.companyName, 'Cached Sigma');
      expect(apiConfigs, isEmpty);
      expect(notifications, 1);
    });

    test('maintenance config with past start date completes without scheduling a timer', () async {
      final service = _FakeSplashService()..currency = 'EGP';
      service.onGetConfig = () => _success(
            _configJson(
              companyName: 'Maintenance Sigma',
              maintenanceMode: _maintenance(
                status: 0,
                customerApp: 1,
                duration: 'customize',
                startDate: '2020-01-01 00:00:00',
              ),
            ),
          );
      final controller = SplashController(splashServiceInterface: service);
      addTearDown(controller.dispose);

      final result = await controller.initConfig(_DummyContext(), null, null);

      expect(result, isTrue);
      expect(
        controller
            .configModel?.maintenanceModeData?.maintenanceTypeAndDuration
            ?.maintenanceDuration,
        'customize',
      );
      expect(controller.configModel?.companyName, 'Maintenance Sigma');
    });
  });

  group('currency helpers', () {
    test('setCurrency stores code, updates selected currency and notifies', () async {
      final service = _FakeSplashService()..currency = 'EGP';
      service.onGetConfig = () => _success(_configJson(companyName: 'Sigma'));
      final controller = SplashController(splashServiceInterface: service);
      addTearDown(controller.dispose);
      await controller.initConfig(_DummyContext(), null, null);
      var notifications = 0;
      controller.addListener(() => notifications++);

      controller.setCurrency(1);

      expect(service.setCurrencyCalls, ['USD']);
      expect(controller.myCurrency?.code, 'USD');
      expect(controller.currencyIndex, 1);
      expect(notifications, 1);

      controller.getCurrencyData('MISSING');
      expect(controller.myCurrency?.code, 'USD');
      expect(controller.currencyIndex, 1);

      controller.getCurrencyData('EGP');
      expect(controller.myCurrency?.code, 'EGP');
      expect(controller.currencyIndex, 0);
      expect(notifications, 1);
    });
  });

  group('business pages', () {
    test('filters privacy policy and keeps default and custom lists separate', () async {
      final service = _FakeSplashService();
      service.onGetBusinessPages = (type) => ApiResponseModel.withSuccess(
            _response('/business-pages/$type', [
              {'id': 1, 'title': 'About', 'slug': 'about-us'},
              {'id': 2, 'title': 'Privacy', 'slug': 'privacy-policy'},
            ]),
          );
      final controller = SplashController(splashServiceInterface: service);
      addTearDown(controller.dispose);
      var notifications = 0;
      controller.addListener(() => notifications++);

      await controller.getBusinessPagesList('default');
      expect(service.businessPageTypes, ['default']);
      expect(controller.defaultBusinessPages!.map((p) => p.slug), ['about-us']);
      expect(controller.businessPages, isNull);
      expect(notifications, 1);

      await controller.getBusinessPagesList('about-us');
      expect(service.businessPageTypes, ['default', 'about-us']);
      expect(controller.businessPages!.map((p) => p.slug), ['about-us']);
      expect(controller.defaultBusinessPages!.map((p) => p.slug), ['about-us']);
      expect(notifications, 2);

      service.onGetBusinessPages = (type) => ApiResponseModel.withError(
            'fail',
            responseValue: _response('/business-pages/$type', {}, statusCode: 500),
          );
      await controller.getBusinessPagesList('default');
      expect(controller.defaultBusinessPages!.map((p) => p.slug), ['about-us']);
      expect(notifications, 3);
    });
  });

  group('simple state methods', () {
    test('flags, announcement toggle and service delegates behave as before', () {
      final service = _FakeSplashService();
      final controller = SplashController(splashServiceInterface: service);
      addTearDown(controller.dispose);
      var notifications = 0;
      controller.addListener(() => notifications++);

      controller.setFirstTimeConnectionCheck(false);
      expect(controller.firstTimeConnectionCheck, isFalse);
      controller.setFromSetting(true);
      expect(controller.fromSetting, isTrue);

      expect(controller.onOff, isTrue);
      controller.changeAnnouncementOnOff(false);
      expect(controller.onOff, isFalse);
      controller.changeAnnouncementOnOff(true);
      expect(controller.onOff, isTrue);
      expect(notifications, 2);

      controller.initSharedPrefData();
      expect(service.initSharedDataCalls, 1);
      expect(controller.showIntro(), isTrue);
      controller.disableIntro();
      expect(service.disableIntroCalls, 1);
      expect(controller.isMaintenanceModeScreen(), isFalse);
    });
  });
}
