import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_sixvalley_ecommerce/data/datasource/remote/dio/dio_client.dart';
import 'package:flutter_sixvalley_ecommerce/data/datasource/remote/dio/logging_interceptor.dart';
import 'package:flutter_sixvalley_ecommerce/di_container.dart' as di;
import 'package:flutter_sixvalley_ecommerce/features/profile/controllers/profile_contrroller.dart';
import 'package:flutter_sixvalley_ecommerce/features/profile/widgets/profile_image_shortcut.dart';

class _ShortcutProfile extends ProfileController {
  _ShortcutProfile() : super(profileServiceInterface: null);

  int getUserInfoCalls = 0;

  @override
  Future<String> getUserInfo(BuildContext context) async {
    getUserInfoCalls++;
    return '1';
  }
}

class _ShortcutAdapter implements HttpClientAdapter {
  final requests = <RequestOptions>[];
  Completer<void>? gate;
  int status = 200;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    if (gate != null) await gate!.future;
    return ResponseBody.fromString('{}', status, headers: {
      Headers.contentTypeHeader: ['application/json'],
    });
  }

  @override
  void close({bool force = false}) {}
}

class _ShortcutHost extends StatelessWidget {
  const _ShortcutHost();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Builder(
        builder: (context) => Center(
          child: TextButton(
            onPressed: () => changeCustomerProfileImage(context),
            child: const Text('change-photo'),
          ),
        ),
      ),
    );
  }
}

const _pickerChannel = MethodChannel('plugins.flutter.io/image_picker');

Future<void> _waitFor(
  WidgetTester tester,
  bool Function() condition, {
  int tries = 200,
}) async {
  for (var i = 0; i < tries; i++) {
    if (condition()) {
      await tester.pump();
      return;
    }
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 5)));
    await tester.pump(const Duration(milliseconds: 20));
  }
  await tester.pump(const Duration(milliseconds: 20));
  expect(condition(), isTrue);
}

void main() {
  late Directory tempDir;
  late File smallFile;
  late File largeFile;
  late String? pickedPath;
  late List<Map<String, dynamic>> pickCalls;
  late _ShortcutAdapter adapter;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    tempDir = Directory.systemTemp.createTempSync('profile_image_shortcut_test');
    smallFile = File('${tempDir.path}${Platform.pathSeparator}avatar.png')
      ..writeAsBytesSync(List<int>.filled(12, 7));
    largeFile = File('${tempDir.path}${Platform.pathSeparator}large.png')
      ..writeAsBytesSync(List<int>.filled(5 * 1024 * 1024 + 1, 1));
    pickedPath = smallFile.path;
    pickCalls = [];
    adapter = _ShortcutAdapter();
    di.sl.registerSingleton<DioClient>(DioClient(
      'https://example.test',
      Dio()..httpClientAdapter = adapter,
      loggingInterceptor: LoggingInterceptor(),
      sharedPreferences: await SharedPreferences.getInstance(),
    ));
  });

  tearDown(() async {
    await di.sl.reset();
    if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
  });

  Future<void> pumpHost(WidgetTester tester, _ShortcutProfile profile) async {
    addTearDown(profile.dispose);
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      _pickerChannel,
      (call) async {
        if (call.method == 'pickImage' && call.arguments is Map) {
          pickCalls.add(Map<String, dynamic>.from(call.arguments as Map));
          return pickedPath;
        }
        return null;
      },
    );
    addTearDown(() => tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(_pickerChannel, null));
    await tester.pumpWidget(ChangeNotifierProvider<ProfileController>.value(
      value: profile,
      child: const MaterialApp(home: _ShortcutHost()),
    ));
    await tester.pumpAndSettle();
  }

  testWidgets('picked image is uploaded with progress dialog then profile reloads',
      (tester) async {
    final profile = _ShortcutProfile();
    await pumpHost(tester, profile);
    adapter.gate = Completer<void>();

    await tester.tap(find.text('change-photo'));
    await _waitFor(tester, () => adapter.requests.length == 1);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(pickCalls, hasLength(1));
    expect(pickCalls.single['source'], 1);
    expect(pickCalls.single['maxWidth'], 1600);
    expect(pickCalls.single['maxHeight'], 1600);
    expect(pickCalls.single['imageQuality'], 85);
    expect(find.text('رفع صورة الملف الشخصي'), findsOneWidget);
    expect(find.text('جاري الرفع'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);

    final request = adapter.requests.single;
    expect(request.method, 'POST');
    expect(request.path, '/api/v1/customer/profile-image');
    final formData = request.data as FormData;
    expect(formData.files, hasLength(1));
    expect(formData.files.single.key, 'image');
    expect(formData.files.single.value.filename, 'avatar.png');
    expect(formData.files.single.value.length, 12);
    expect(find.text('تم تحديث صورة الملف الشخصي.'), findsNothing);

    adapter.gate!.complete();
    await _waitFor(
      tester,
      () => find.text('تم تحديث صورة الملف الشخصي.').evaluate().isNotEmpty,
    );
    await tester.pump(const Duration(milliseconds: 300));

    expect(profile.getUserInfoCalls, 1);
    expect(find.text('رفع صورة الملف الشخصي'), findsNothing);
    expect(find.text('تم تحديث صورة الملف الشخصي.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('image larger than 5 MB is rejected before upload',
      (tester) async {
    final profile = _ShortcutProfile();
    pickedPath = largeFile.path;
    await pumpHost(tester, profile);

    await tester.tap(find.text('change-photo'));
    await _waitFor(
      tester,
      () => find
          .text(
              'تعذر تحديث الصورة. اختر صورة JPG أو PNG أو WebP أقل من 5 ميجابايت وأعد المحاولة.')
          .evaluate()
          .isNotEmpty,
    );
    await tester.pumpAndSettle();

    expect(adapter.requests, isEmpty);
    expect(profile.getUserInfoCalls, 0);
    expect(find.text('رفع صورة الملف الشخصي'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('cancelled picker returns quietly without any request',
      (tester) async {
    final profile = _ShortcutProfile();
    pickedPath = null;
    await pumpHost(tester, profile);

    await tester.tap(find.text('change-photo'));
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 5)));
      await tester.pump(const Duration(milliseconds: 20));
    }

    expect(pickCalls, hasLength(1));
    expect(adapter.requests, isEmpty);
    expect(profile.getUserInfoCalls, 0);
    expect(find.text('رفع صورة الملف الشخصي'), findsNothing);
    expect(find.text('تم تحديث صورة الملف الشخصي.'), findsNothing);
    expect(find.textContaining('تعذر تحديث الصورة'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('failed upload closes the dialog and reports the error',
      (tester) async {
    final profile = _ShortcutProfile();
    await pumpHost(tester, profile);
    adapter.status = 500;

    await tester.tap(find.text('change-photo'));
    await _waitFor(
      tester,
      () => find
          .text(
              'تعذر تحديث الصورة. اختر صورة JPG أو PNG أو WebP أقل من 5 ميجابايت وأعد المحاولة.')
          .evaluate()
          .isNotEmpty,
    );
    await tester.pumpAndSettle();

    expect(adapter.requests, hasLength(1));
    expect(profile.getUserInfoCalls, 0);
    expect(find.text('رفع صورة الملف الشخصي'), findsNothing);
    expect(find.text('تم تحديث صورة الملف الشخصي.'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
