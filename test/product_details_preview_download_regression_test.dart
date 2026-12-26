import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_sixvalley_ecommerce/features/product_details/controllers/product_details_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/product_details/domain/services/product_details_service_interface.dart';
import 'package:flutter_sixvalley_ecommerce/localization/app_localization.dart';
import 'package:flutter_sixvalley_ecommerce/main.dart' show navigatorKey;
import 'package:flutter_test/flutter_test.dart';

class _Labels extends AppLocalization {
  _Labels(super.locale)
      : values = jsonDecode(
            File('assets/language/${locale.languageCode}.json')
                .readAsStringSync()) as Map<String, dynamic>;
  final Map<String, dynamic> values;
  @override
  String? translate(String? key) => values[key]?.toString() ?? key;
}

class _LabelsDelegate extends LocalizationsDelegate<AppLocalization> {
  const _LabelsDelegate();
  @override
  bool isSupported(Locale locale) => true;
  @override
  Future<AppLocalization> load(Locale locale) =>
      SynchronousFuture(_Labels(locale));
  @override
  bool shouldReload(covariant LocalizationsDelegate<AppLocalization> old) =>
      false;
}

class _FakeResponse extends Fake implements HttpClientResponse {
  @override
  int get statusCode => 500;
  @override
  StreamSubscription<List<int>> listen(
          void Function(List<int> event)? onData,
          {Function? onError,
          void Function()? onDone,
          bool? cancelOnError}) =>
      const Stream<List<int>>.empty().listen(onData,
          onError: onError, onDone: onDone, cancelOnError: cancelOnError);
}

class _FakeService extends Fake implements ProductDetailsServiceInterface {
  @override
  Future<dynamic> get(String productID) => throw UnimplementedError();
  @override
  Future<dynamic> getCount(String productID) => throw UnimplementedError();
  @override
  Future<dynamic> getSharableLink(String productID) => throw UnimplementedError();
  @override
  Future<HttpClientResponse> previewDownload(String url) async =>
      _FakeResponse();
}

void main() {
  testWidgets('previewDownload disposes its temporary text controller',
      (tester) async {
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
        const MethodChannel('flutter.baseflow.com/permissions/methods'),
        (call) async {
      if (call.method == 'checkPermissionStatus') return 1;
      if (call.method == 'requestPermissions') return <int, int>{};
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(
        const MethodChannel('flutter.baseflow.com/permissions/methods'), null));

    await tester.pumpWidget(MaterialApp(
      navigatorKey: navigatorKey,
      locale: const Locale('en'),
      supportedLocales: const [Locale('en')],
      localizationsDelegates: const [
        _LabelsDelegate(),
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      home: const Scaffold(body: Text('HOME')),
    ));
    navigatorKey.currentState!.push(MaterialPageRoute<void>(
        builder: (_) => const Scaffold(body: Text('DOWNLOAD_ROUTE'))));
    await tester.pumpAndSettle();

    final controller = ProductDetailsController(
        productDetailsServiceInterface: _FakeService());
    addTearDown(controller.dispose);

    final created = <TextEditingController>{};
    final disposed = <TextEditingController>{};
    void listener(ObjectEvent event) {
      if (event.object is TextEditingController) {
        final ctrl = event.object as TextEditingController;
        if (event is ObjectCreated) {
          created.add(ctrl);
        } else if (event is ObjectDisposed) {
          disposed.add(ctrl);
        }
      }
    }

    FlutterMemoryAllocations.instance.addListener(listener);
    addTearDown(() => FlutterMemoryAllocations.instance.removeListener(listener));
    await tester.runAsync(() async {
      controller.previewDownload(
          url: 'https://example.test/fail.pdf',
          fileName: 'fail.pdf',
          isIos: true);
      for (var i = 0; i < 200 && controller.isDownloadLoading; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
    await tester.pumpAndSettle();

    expect(controller.isDownloadLoading, isFalse);
    expect(created, isNotEmpty);
    expect(disposed.containsAll(created), isTrue);
  });
}
