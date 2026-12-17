import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_sixvalley_ecommerce/data/model/api_response.dart';
import 'package:flutter_sixvalley_ecommerce/features/chat/controllers/chat_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/chat/domain/services/chat_service_interface.dart';
import 'package:flutter_sixvalley_ecommerce/features/chat/widgets/search_inbox_widget.dart';
import 'package:provider/provider.dart';

class _FakeChatService implements ChatServiceInterface {
  final List<(String, String)> searchCalls = [];

  @override
  Future<dynamic> searchChat(String type, String search) async {
    searchCalls.add((type, search));
    return ApiResponseModel.withSuccess(Response<dynamic>(
      requestOptions: RequestOptions(path: '/search'),
      statusCode: 200,
      data: [
        {
          'id': 1,
          'message': 'نتيجة',
          'seller_id': 3,
        }
      ],
    ));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets('shows hint and toggles clear button with suffix state',
      (tester) async {
    final service = _FakeChatService();
    final controller = ChatController(chatServiceInterface: service);
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      ChangeNotifierProvider<ChatController>.value(
        value: controller,
        child: const MaterialApp(
          home: Scaffold(
            body: SearchInboxWidget(hintText: 'ابحث في الرسائل'),
          ),
        ),
      ),
    );

    expect(find.byType(TextFormField), findsOneWidget);
    expect(find.text('ابحث في الرسائل'), findsOneWidget);
    expect(find.byIcon(Icons.search_outlined), findsOneWidget);
    expect(find.byIcon(Icons.cancel_outlined), findsNothing);
    expect(controller.isActiveSuffixIcon, isFalse);

    await tester.enterText(find.byType(TextFormField), 'طلب');
    await tester.pump();
    expect(controller.isActiveSuffixIcon, isTrue);
    expect(find.byIcon(Icons.cancel_outlined), findsOneWidget);
    expect(find.byIcon(Icons.search_outlined), findsNothing);

    await tester.tap(find.byIcon(Icons.cancel_outlined));
    await tester.pump();
    final editable = tester.widget<EditableText>(find.byType(EditableText));
    expect(editable.controller.text, isEmpty);
    expect(controller.isActiveSuffixIcon, isFalse);
    expect(find.byIcon(Icons.search_outlined), findsOneWidget);
  });

  testWidgets('whitespace-only input keeps search icon despite suffix state',
      (tester) async {
    final controller = ChatController(chatServiceInterface: _FakeChatService());
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      ChangeNotifierProvider<ChatController>.value(
        value: controller,
        child: const MaterialApp(
          home: Scaffold(body: SearchInboxWidget(hintText: 'search')),
        ),
      ),
    );

    await tester.enterText(find.byType(TextFormField), '   ');
    await tester.pump();
    expect(controller.isActiveSuffixIcon, isTrue);
    expect(find.byIcon(Icons.search_outlined), findsOneWidget);
    expect(find.byIcon(Icons.cancel_outlined), findsNothing);
  });

  testWidgets('submit searches seller and delivery and clears on empty submit',
      (tester) async {
    final service = _FakeChatService();
    final controller = ChatController(chatServiceInterface: service);
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      ChangeNotifierProvider<ChatController>.value(
        value: controller,
        child: const MaterialApp(
          home: Scaffold(body: SearchInboxWidget(hintText: 'search')),
        ),
      ),
    );

    await tester.enterText(find.byType(TextFormField), 'سؤال');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();

    expect(service.searchCalls, [
      ('seller', 'سؤال'),
      ('delivery-man', 'سؤال'),
    ]);
    expect(controller.isSearchComplete, isTrue);
    expect(controller.searchChatModel, isNotNull);
    expect(controller.searchDeliverymanChatModel, isNotNull);
    expect(controller.searchChatModel!.chat, hasLength(1));

    await tester.enterText(find.byType(TextFormField), '   ');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();

    expect(service.searchCalls, hasLength(2));
    final editable = tester.widget<EditableText>(find.byType(EditableText));
    expect(editable.controller.text, isEmpty);
    expect(tester.takeException(), isNull);
  });
}
