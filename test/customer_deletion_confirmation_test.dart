import 'dart:async';
import 'package:flutter_sixvalley_ecommerce/features/auth/controllers/auth_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/auth/domain/services/auth_service_interface.dart';
import 'dart:typed_data';
import 'package:flutter_sixvalley_ecommerce/features/profile/domain/repositories/profile_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_sixvalley_ecommerce/di_container.dart' as di;
import 'package:flutter_sixvalley_ecommerce/data/datasource/remote/dio/dio_client.dart';
import 'package:flutter_sixvalley_ecommerce/data/datasource/remote/dio/logging_interceptor.dart';
import 'package:flutter_sixvalley_ecommerce/features/profile/widgets/account_deletion_sheet.dart';
import 'package:flutter_sixvalley_ecommerce/localization/controllers/localization_controller.dart';

class DeletionAuth implements AuthServiceInterface {
  String session = 'initial';
  final cleanup = <String>[];

  @override
  String getUserToken() => session;

  @override
  Future<bool> clearSharedData() async {
    cleanup.add('session');
    return true;
  }

  @override
  Future<bool> clearUserEmailAndPassword() async {
    cleanup.add('remembered');
    return true;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class DeletionAdapter implements HttpClientAdapter {
  Completer<void>? finish;
  final List<RequestOptions> requests = [];
  @override
  Future<ResponseBody> fetch(RequestOptions options,
      Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    requests.add(options);
    final path = options.path;
    if (path.endsWith('/finish') && finish != null) {
      await finish!.future;
      return ResponseBody.fromString('{"deleted":true}', 200,
          headers: {Headers.contentTypeHeader: ['application/json']});
    }
    final body = path.endsWith('/begin')
        ? '{"flow_token":"${'a' * 64}","stage":2}'
        : path.endsWith('/reason')
            ? '{"stage":3}'
            : '{"errors":{"deletion":["لا يمكن حذف الحساب أثناء وجود طلبات جارية. تواصل مع الدعم لإتمامها أولًا."]}}';
    return ResponseBody.fromString(body, path.endsWith('/finish') ? 422 : 200,
        headers: {
          Headers.contentTypeHeader: ['application/json']
        });
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  late DeletionAuth service;
  late DeletionAdapter adapter;
  late LocalizationController localization;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    service = DeletionAuth();
    adapter = DeletionAdapter();
    final client = DioClient(
        'https://example.test', Dio()..httpClientAdapter = adapter,
        loggingInterceptor: LoggingInterceptor(),
        sharedPreferences: preferences);
    di.sl.registerSingleton<DioClient>(client);
    localization = LocalizationController(
        sharedPreferences: preferences, dioClient: client);
  });
  tearDown(() async {
    localization.dispose();
    await di.sl.reset();
  });

  test('legacy deletion cannot bypass the three stages', () async {
    final profile = ProfileRepository(
        dioClient: di.sl<DioClient>(),
        sharedPreferences: await SharedPreferences.getInstance());
    final result = await profile.delete(123);
    expect(result.isSuccess, isFalse);
    expect(result.error, isNotEmpty);
    expect(adapter.requests, isEmpty);
  });

  Future<void> show(WidgetTester tester) async {
    await tester.pumpWidget(ChangeNotifierProvider.value(
        value: localization,
        child: ChangeNotifierProvider(
          create: (_) => AuthController(authServiceInterface: service),
          child: MaterialApp(
            home: Builder(
                builder: (context) => Scaffold(
                    body: TextButton(
                        onPressed: () => showModalBottomSheet<void>(
                            context: context,
                            isScrollControlled: true,
                            builder: (_) => const DeleteAccountBottomSheet(
                                customerId: '123')),
                        child: const Text('Open'))))))));
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
  }

  testWidgets('cancel closes the sheet without any deletion request',
      (tester) async {
    await show(tester);
    expect(find.text('كلمة المرور الحالية'), findsOneWidget);
    await tester.tap(find.text('إلغاء'));
    await tester.pumpAndSettle();
    expect(adapter.requests, isEmpty);
    expect(find.byType(DeleteAccountBottomSheet), findsNothing);
  });

  Future<void> submitDeletion(WidgetTester tester) async {
    await show(tester);
    await tester.enterText(find.byType(TextField), 'secret-1');
    await tester.pump();
    await tester.tap(find.text('متابعة'));
    await tester.pumpAndSettle();
    expect(adapter.requests.single.path,
        '/api/v1/customer/account-deletion/begin');
    expect(adapter.requests.single.data, {'password': 'secret-1'});

    // The reason needs 150 letters before it can be sent.
    await tester.enterText(find.byType(TextField), 'س' * 148 + '😀');
    await tester.pump();
    await tester.tap(find.text('متابعة'));
    await tester.pumpAndSettle();
    expect(adapter.requests, hasLength(1));
    await tester.enterText(find.byType(TextField), 'س' * 150);
    await tester.pump();
    await tester.tap(find.text('متابعة'));
    await tester.pumpAndSettle();
    expect(adapter.requests.last.path,
        '/api/v1/customer/account-deletion/reason');

    // The last step needs the password and the checkbox.
    await tester.enterText(find.byType(TextField), 'secret-1');
    await tester.pump();
    await tester.tap(find.text('حذف الحساب').last);
    await tester.pumpAndSettle();
    expect(adapter.requests, hasLength(2));
    await tester.enterText(find.byType(TextField), '');
    await tester.tap(find.byType(Checkbox));
    await tester.pump();
    await tester.tap(find.text('حذف الحساب').last);
    await tester.pumpAndSettle();
    expect(adapter.requests, hasLength(2));
    await tester.enterText(find.byType(TextField), 'secret-1');
    await tester.pump();
    await tester.tap(find.text('حذف الحساب').last);
    if (adapter.finish == null) {
      await tester.pumpAndSettle();
    } else {
      for (var frame = 0; frame < 10 && adapter.requests.length < 3; frame++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
    }
    expect(adapter.requests, hasLength(3));
    expect(adapter.requests.last.path,
        '/api/v1/customer/account-deletion/finish');
    expect(adapter.requests.last.data,
        {'flow_token': 'a' * 64, 'password': 'secret-1', 'confirmation': true});
    expect(adapter.requests.any((r) => r.path.endsWith('/confirm')), isFalse);
  }

  for (final switchSession in [false, true]) {
    testWidgets('late deletion cleans only its own login, switch=$switchSession',
        (tester) async {
      adapter.finish = Completer<void>();
      await submitDeletion(tester);
      Navigator.of(tester.element(find.byType(DeleteAccountBottomSheet))).pop();
      await tester.pumpAndSettle();
      if (switchSession) service.session = 'replacement';
      adapter.finish!.complete();
      await tester.pumpAndSettle();
      expect(service.cleanup, switchSession ? isEmpty : equals(['session', 'remembered']));
    });
  }

  testWidgets('deletion takes the password, the reason and the password again',
      (tester) async {
    await submitDeletion(tester);
    expect(service.cleanup, isEmpty);
    expect(find.text('لا يمكن حذف الحساب أثناء وجود طلبات جارية. تواصل مع الدعم لإتمامها أولًا.'),
        findsOneWidget);
    expect(find.byType(DeleteAccountBottomSheet), findsOneWidget);
  });
}
