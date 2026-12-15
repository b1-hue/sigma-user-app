import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_sixvalley_ecommerce/data/datasource/remote/dio/dio_client.dart';
import 'package:flutter_sixvalley_ecommerce/data/datasource/remote/dio/logging_interceptor.dart';
import 'package:flutter_sixvalley_ecommerce/features/order_details/domain/repositories/order_details_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('legacy order edit methods cannot submit a second payment', () async {
    SharedPreferences.setMockInitialValues({});
    final dio = Dio();
    addTearDown(() => dio.close(force: true));
    final client = DioClient('https://local.example.test', dio,
        loggingInterceptor: LoggingInterceptor(),
        sharedPreferences: await SharedPreferences.getInstance());
    var count = 0;
    dio.interceptors.add(InterceptorsWrapper(onRequest: (request, handler) {
      count++;
      handler.resolve(Response(requestOptions: request, statusCode: 410));
    }));
    final repository = OrderDetailsRepository(dioClient: client);
    final results = await Future.wait([
      repository.duePaymentByCod(1, 'cod', null),
      repository.duePaymentByWallet(1, 'wallet'),
      repository.duePaymentByDigitalPayment(1, 'digital', null, null, null),
      repository.duePaymentByOfflinePayment(1, 'offline', null, null),
    ]);
    expect(count, 0);
    for (final result in results) {
      expect(result.error, isNotEmpty);
      expect(result.response, isNull);
    }
  });

  test('order edits keep refunds and cannot prompt for another payment', () {
    final screen = File('lib/features/order_details/screens/order_details_screen.dart')
        .readAsStringSync();
    expect(screen, isNot(contains('pay_due_bill')));
    expect(screen, contains('amount_to_be_returned'));
    final router = File('lib/helper/route_healper.dart').readAsStringSync();
    expect(router, isNot(contains('order_offline.OrderOfflinePaymentScreen')));
    expect(router, contains('return OfflinePaymentScreen('));
    final retry = File('lib/features/order/screens/order_payment_retry_screen.dart')
        .readAsStringSync();
    expect(retry, contains('payment-proof/retry'));
    expect(retry, contains('request_key'));
  });
}
