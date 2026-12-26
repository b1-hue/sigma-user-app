import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_downloader/flutter_downloader.dart';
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

class _FakeHttpClientResponse extends Fake implements HttpClientResponse {
  _FakeHttpClientResponse(this.statusCode, {List<List<int>> chunks = const []})
      : _stream = Stream<List<int>>.fromIterable(chunks);
  @override
  final int statusCode;
  final Stream<List<int>> _stream;
  @override
  StreamSubscription<List<int>> listen(
          void Function(List<int> event)? onData,
          {Function? onError,
          void Function()? onDone,
          bool? cancelOnError}) =>
      _stream.listen(onData,
          onError: onError, onDone: onDone, cancelOnError: cancelOnError);
}

class _FakeService extends Fake implements ProductDetailsServiceInterface {
  Future<HttpClientResponse> Function(String url)? onPreviewDownload;
  final List<String> previewCalls = [];
  @override
  Future<dynamic> get(String productID) => throw UnimplementedError();
  @override
  Future<dynamic> getCount(String productID) => throw UnimplementedError();
  @override
  Future<dynamic> getSharableLink(String productID) => throw UnimplementedError();
  @override
  Future<HttpClientResponse> previewDownload(String url) {
    previewCalls.add(url);
    return onPreviewDownload!(url);
  }
}

Directory? _prepareDownloadDirectory() {
  final dir = Directory('/storage/emulated/0/Download');
  if (dir.existsSync()) return null;
  Directory topmostMissing = dir;
  while (true) {
    final parent = topmostMissing.parent;
    if (parent.path == topmostMissing.path || parent.existsSync()) break;
    topmostMissing = parent;
  }
  try {
    dir.createSync(recursive: true);
  } catch (_) {
    return null;
  }
  return topmostMissing;
}

Future<void> _runPreview(WidgetTester tester,
    ProductDetailsController controller, void Function() start) async {
  await tester.runAsync(() async {
    start();
    for (var i = 0; i < 200 && controller.isDownloadLoading; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    await Future<void>.delayed(const Duration(milliseconds: 80));
  });
}

Future<List<Map<String, dynamic>>> _mockChannels(
    WidgetTester tester, List<Map<String, dynamic>> managerCalls,
    {String? enqueueResult = 'task-1'}) async {
  final messenger = tester.binding.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(
      const MethodChannel('flutter.baseflow.com/permissions/methods'),
      (call) async {
    if (call.method == 'checkPermissionStatus') return 1;
    if (call.method == 'requestPermissions') return <int, int>{};
    return null;
  });
  final enqueueCalls = <Map<String, dynamic>>[];
  messenger.setMockMethodCallHandler(
      const MethodChannel('vn.hunghd/downloader'), (call) async {
    if (call.method == 'enqueue') {
      enqueueCalls.add(Map<String, dynamic>.from(call.arguments as Map));
      return enqueueResult;
    }
    return null;
  });
  messenger.setMockMethodCallHandler(
      const MethodChannel('open_file_manager'), (call) async {
    if (call.method == 'openFileManager') {
      managerCalls.add(Map<String, dynamic>.from(call.arguments as Map));
    }
    return true;
  });
  addTearDown(() {
    messenger.setMockMethodCallHandler(
        const MethodChannel('flutter.baseflow.com/permissions/methods'), null);
    messenger.setMockMethodCallHandler(
        const MethodChannel('vn.hunghd/downloader'), null);
    messenger.setMockMethodCallHandler(
        const MethodChannel('open_file_manager'), null);
  });
  return enqueueCalls;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Widget wrap() => MaterialApp(
        navigatorKey: navigatorKey,
        locale: const Locale('en'),
        supportedLocales: const [Locale('en')],
        localizationsDelegates: const [
          _LabelsDelegate(),
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        home: const Scaffold(body: Text('HOME')),
      );

  Future<void> pushDownloadRoute(WidgetTester tester) async {
    navigatorKey.currentState!.push(MaterialPageRoute<void>(
        builder: (_) => const Scaffold(body: Text('DOWNLOAD_ROUTE'))));
    await tester.pumpAndSettle();
  }

  testWidgets('Android enqueue sends exact fields and pops for supported types',
      (tester) async {
    final cleanup = _prepareDownloadDirectory();
    if (cleanup != null) {
      addTearDown(() {
        if (cleanup.existsSync()) cleanup.deleteSync(recursive: true);
      });
    }
    final managerCalls = <Map<String, dynamic>>[];
    final enqueueCalls = await _mockChannels(tester, managerCalls);
    if (!FlutterDownloader.initialized) {
      await tester.runAsync(() => FlutterDownloader.initialize());
    }
    await tester.pumpWidget(wrap());
    await pushDownloadRoute(tester);
    final service = _FakeService();
    final controller =
        ProductDetailsController(productDetailsServiceInterface: service);
    addTearDown(controller.dispose);
    var notifications = 0;
    controller.addListener(() => notifications++);
    final name = 'c09_preview_${DateTime.now().microsecondsSinceEpoch}.pdf';
    final file = File('/storage/emulated/0/Download/$name');
    addTearDown(() {
      if (file.existsSync()) file.deleteSync();
    });

    await _runPreview(
        tester,
        controller,
        () => controller.previewDownload(
            url: 'https://example.test/$name', fileName: name));
    await tester.pumpAndSettle();

    expect(enqueueCalls.single['url'], 'https://example.test/$name');
    expect(enqueueCalls.single['saved_dir'], '/storage/emulated/0/Download');
    expect(enqueueCalls.single['file_name'], name);
    expect(enqueueCalls.single['show_notification'], true);
    expect(enqueueCalls.single['save_in_public_storage'], true);
    expect(enqueueCalls.single['open_file_from_notification'], true);
    expect(controller.isDownloadLoading, isFalse);
    expect(find.text('DOWNLOAD_ROUTE'), findsNothing);
    expect(managerCalls, isEmpty);
    expect(notifications, greaterThanOrEqualTo(2));
  });

  testWidgets('Android unsupported extension opens file manager and reports success snackbar; null task reports failure',
      (tester) async {
    final cleanup = _prepareDownloadDirectory();
    if (cleanup != null) {
      addTearDown(() {
        if (cleanup.existsSync()) cleanup.deleteSync(recursive: true);
      });
    }
    final managerCalls = <Map<String, dynamic>>[];
    final enqueueCalls = await _mockChannels(tester, managerCalls);
    if (!FlutterDownloader.initialized) {
      await tester.runAsync(() => FlutterDownloader.initialize());
    }
    await tester.pumpWidget(wrap());
    await pushDownloadRoute(tester);
    final service = _FakeService();
    final controller =
        ProductDetailsController(productDetailsServiceInterface: service);
    addTearDown(controller.dispose);
    final name = 'c09_preview_${DateTime.now().microsecondsSinceEpoch}.zip';
    final file = File('/storage/emulated/0/Download/$name');
    addTearDown(() {
      if (file.existsSync()) file.deleteSync();
    });

    await _runPreview(
        tester,
        controller,
        () => controller.previewDownload(
            url: 'https://example.test/$name', fileName: name));
    await tester.pump();

    expect(enqueueCalls, hasLength(1));
    expect(managerCalls, hasLength(1));
    expect(find.text('DOWNLOAD_ROUTE'), findsOneWidget);
    expect(find.text('Product downloaded successfully'), findsOneWidget);
    expect(controller.isDownloadLoading, isFalse);
    ScaffoldMessenger.of(navigatorKey.currentContext!).clearSnackBars();
    await tester.pump();

    // Null task id -> failure snackbar and pop.
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('vn.hunghd/downloader'), (call) async => null);
    final failName =
        'c09_preview_${DateTime.now().microsecondsSinceEpoch}_fail.pdf';
    final failFile = File('/storage/emulated/0/Download/$failName');
    addTearDown(() {
      if (failFile.existsSync()) failFile.deleteSync();
    });
    await _runPreview(
        tester,
        controller,
        () => controller.previewDownload(
            url: 'https://example.test/$failName', fileName: failName));
    await tester.pumpAndSettle();
    expect(controller.isDownloadLoading, isFalse);
    expect(find.text('DOWNLOAD_ROUTE'), findsNothing);
    expect(find.text('Product download failed'), findsOneWidget);
  });

  testWidgets('existing Android file shows already-downloaded warning without enqueueing',
      (tester) async {
    final cleanup = _prepareDownloadDirectory();
    if (cleanup != null) {
      addTearDown(() {
        if (cleanup.existsSync()) cleanup.deleteSync(recursive: true);
      });
    }
    final managerCalls = <Map<String, dynamic>>[];
    final enqueueCalls = await _mockChannels(tester, managerCalls);
    if (!FlutterDownloader.initialized) {
      await tester.runAsync(() => FlutterDownloader.initialize());
    }
    await tester.pumpWidget(wrap());
    final service = _FakeService();
    final controller =
        ProductDetailsController(productDetailsServiceInterface: service);
    addTearDown(controller.dispose);
    final name = 'c09_existing_${DateTime.now().microsecondsSinceEpoch}.pdf';
    final file = File('/storage/emulated/0/Download/$name')
      ..writeAsStringSync('ready');
    addTearDown(() {
      if (file.existsSync()) file.deleteSync();
    });

    await _runPreview(
        tester,
        controller,
        () => controller.previewDownload(
            url: 'https://example.test/$name', fileName: name));
    await tester.pump();

    expect(enqueueCalls, isEmpty);
    expect(controller.isDownloadLoading, isFalse);
    expect(find.text('File already downloaded'), findsOneWidget);
  });

  testWidgets('preview transport exceptions reset loading and notify listeners', (tester) async {
    await _mockChannels(tester, []);
    await tester.pumpWidget(wrap());
    final service = _FakeService()
      ..onPreviewDownload = (_) async => throw const SocketException('offline');
    final controller = ProductDetailsController(productDetailsServiceInterface: service);
    addTearDown(controller.dispose);
    final loading = <bool>[];
    controller.addListener(() => loading.add(controller.isDownloadLoading));
    await _runPreview(tester, controller, () => controller.previewDownload(
      url: 'https://example.test/fail.pdf', fileName: 'fail.pdf', isIos: true));
    await tester.pumpAndSettle();
    expect(loading, [true, false]);
    expect(find.text('Product download failed'), findsOneWidget);
  });

  testWidgets('iOS failure branch shows failure snackbar and pops the route',
      (tester) async {
    final managerCalls = <Map<String, dynamic>>[];
    await _mockChannels(tester, managerCalls);
    await tester.pumpWidget(wrap());
    await pushDownloadRoute(tester);
    final service = _FakeService()
      ..onPreviewDownload = (url) async => _FakeHttpClientResponse(500);
    final controller =
        ProductDetailsController(productDetailsServiceInterface: service);
    addTearDown(controller.dispose);

    await _runPreview(
        tester,
        controller,
        () => controller.previewDownload(
            url: 'https://example.test/fail.pdf',
            fileName: 'fail.pdf',
            isIos: true));
    await tester.pumpAndSettle();

    expect(service.previewCalls, ['https://example.test/fail.pdf']);
    expect(controller.isDownloadLoading, isFalse);
    expect(find.text('DOWNLOAD_ROUTE'), findsNothing);
    expect(find.text('Product download failed'), findsOneWidget);
  });

  testWidgets('iOS success branch saves stream data to a file and pops',
      (tester) async {
    final cleanup = _prepareDownloadDirectory();
    if (cleanup != null) {
      addTearDown(() {
        if (cleanup.existsSync()) cleanup.deleteSync(recursive: true);
      });
    }
    final managerCalls = <Map<String, dynamic>>[];
    await _mockChannels(tester, managerCalls);
    await tester.pumpWidget(wrap());
    await pushDownloadRoute(tester);
    final service = _FakeService()
      ..onPreviewDownload = (url) async =>
          _FakeHttpClientResponse(200, chunks: [[1, 2, 3]]);
    final controller =
        ProductDetailsController(productDetailsServiceInterface: service);
    addTearDown(controller.dispose);
    final name = 'c09_ios_${DateTime.now().microsecondsSinceEpoch}.pdf';
    final saved = File('/storage/emulated/0/Download/$name');
    addTearDown(() {
      if (saved.existsSync()) saved.deleteSync();
    });

    await _runPreview(
        tester,
        controller,
        () => controller.previewDownload(
            url: 'https://example.test/$name',
            fileName: name,
            isIos: true));
    await tester.pumpAndSettle();

    expect(controller.isDownloadLoading, isFalse);
    expect(find.text('DOWNLOAD_ROUTE'), findsNothing);
    expect(find.text('Product downloaded successfully'), findsOneWidget);
    expect(saved.existsSync(), isTrue);
    expect(saved.readAsBytesSync(), [1, 2, 3]);
  });
}
