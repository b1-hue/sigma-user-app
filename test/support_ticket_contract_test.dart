import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_sixvalley_ecommerce/data/datasource/remote/dio/dio_client.dart';
import 'package:flutter_sixvalley_ecommerce/data/datasource/remote/dio/logging_interceptor.dart';
import 'package:flutter_sixvalley_ecommerce/features/support/domain/repositories/support_ticket_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('closing a support ticket posts to its numeric Laravel route', () async {
    SharedPreferences.setMockInitialValues({});
    final dio = Dio();
    addTearDown(() => dio.close(force: true));
    final client = DioClient('https://api.example.test', dio,
        loggingInterceptor: LoggingInterceptor(),
        sharedPreferences: await SharedPreferences.getInstance());
    final requests = <RequestOptions>[];
    dio.interceptors.add(InterceptorsWrapper(onRequest: (request, handler) {
      requests.add(request);
      handler.resolve(Response(requestOptions: request, statusCode: 200));
    }));
    final repository = SupportTicketRepository(dioClient: client);
    final result = await repository.closeSupportTicket('17');
    expect(requests.single.method, 'POST');
    expect(requests.single.path, '/api/v1/customer/support-ticket/close/17');
    expect(result.response?.statusCode, 200);
  });
}
