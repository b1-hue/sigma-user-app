import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_sixvalley_ecommerce/data/model/api_response.dart';
import 'package:flutter_sixvalley_ecommerce/data/model/image_full_url.dart';
import 'package:flutter_sixvalley_ecommerce/features/chat/controllers/chat_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/chat/domain/models/chat_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/chat/domain/services/chat_service_interface.dart';
import 'package:flutter_sixvalley_ecommerce/features/chat/widgets/chat_item_widget.dart';
import 'package:flutter_sixvalley_ecommerce/features/splash/controllers/splash_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/splash/domain/models/config_model.dart';
import 'package:flutter_sixvalley_ecommerce/main.dart';
import 'package:provider/provider.dart';

class _RecordingChatService implements ChatServiceInterface {
  final List<(int, String)> seenCalls = [];

  @override
  Future<dynamic> seenMessage(int id, String type) async {
    seenCalls.add((id, type));
    return ApiResponseModel.withSuccess(Response<dynamic>(
      requestOptions: RequestOptions(path: '/seen'),
      statusCode: 200,
      data: {'message': 'ok'},
    ));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeSplash extends Fake
    with ChangeNotifier
    implements SplashController {
  _FakeSplash(this.configModel);

  @override
  final ConfigModel? configModel;
}

String _recentIso() => DateTime.now()
    .toUtc()
    .subtract(const Duration(minutes: 5))
    .toIso8601String();

ConfigModel _config({
  String? inHouseName,
  bool temporaryClose = false,
  bool inhouseVacation = false,
}) {
  return ConfigModel(
    inHouseShop: inHouseName == null
        ? null
        : InHouseShop(
            name: inHouseName,
            imageFullUrl: ImageFullUrl(
              key: 'k',
              path: 'https://example.test/inhouse.png',
              status: 200,
            ),
          ),
    inhouseTemporaryClose: InhouseTemporaryClose(status: temporaryClose),
    inhouseVacationAdd: InhouseVacationAdd(status: inhouseVacation),
  );
}

Future<void> _pumpItem(
  WidgetTester tester, {
  required Chat? chat,
  required ChatController controller,
  required _FakeSplash splash,
  required VoidCallback callBack,
  int? userTypeIndex,
  GlobalKey<NavigatorState>? key,
}) async {
  Widget buildApp(Widget home, {Key? navKey}) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<SplashController>.value(value: splash),
        ChangeNotifierProvider<ChatController>.value(value: controller),
      ],
      child: MaterialApp(
        navigatorKey: navKey as GlobalKey<NavigatorState>?,
        home: home,
      ),
    );
  }

  if (userTypeIndex != null) {
    late BuildContext tempContext;
    await tester.pumpWidget(buildApp(Builder(builder: (context) {
      tempContext = context;
      return const SizedBox();
    })));
    controller.setUserTypeIndex(tempContext, userTypeIndex);
  }
  await tester.pumpWidget(buildApp(
    Scaffold(
      body: ChatItemWidget(
        chat: chat,
        chatProvider: controller,
        callBack: callBack,
      ),
    ),
    navKey: key,
  ));
}

void main() {
  testWidgets('seller without shops still renders the message', (tester) async {
    final controller = ChatController(chatServiceInterface: _RecordingChatService());
    final splash = _FakeSplash(_config());
    addTearDown(controller.dispose);
    addTearDown(splash.dispose);
    await _pumpItem(tester,
        chat: Chat.fromJson({
          'id': 3, 'message': 'No shop yet', 'seller_id': 5,
          'unseen_message_count': 0, 'created_at': _recentIso(),
          'seller_info': {'shops': []},
        }),
        controller: controller, splash: splash, callBack: () {}, userTypeIndex: 1);
    expect(find.text('No shop yet'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('seller chat shows shop, message, unseen badge; tap marks seen',
      (tester) async {
    final service = _RecordingChatService();
    final controller = ChatController(chatServiceInterface: service);
    addTearDown(controller.dispose);
    final splash = _FakeSplash(_config());
    addTearDown(splash.dispose);
    bool tapped = false;
    final chat = Chat.fromJson({
      'id': 3,
      'message': 'مرحبا',
      'seller_id': 5,
      'unseen_message_count': 2,
      'created_at': _recentIso(),
      'seller_info': {
        'shops': [
          {
            'id': 1,
            'seller_id': 5,
            'name': 'صيدلية النور',
            'temporary_close': false,
            'image_full_url': {
              'key': 'k',
              'path': 'https://example.test/shop.png',
              'status': 200,
            },
          }
        ]
      },
    });

    await _pumpItem(tester,
        chat: chat,
        controller: controller,
        splash: splash,
        callBack: () => tapped = true,
        userTypeIndex: 1);

    expect(find.text('صيدلية النور'), findsOneWidget);
    expect(find.text('مرحبا'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(find.text('temporary_closed'), findsNothing);

    await tester.tap(find.byType(InkWell));
    await tester.pumpAndSettle();
    expect(service.seenCalls, [(5, 'seller')]);
    expect(tapped, isTrue);
  });

  testWidgets('admin chat shows in-house shop name and temporary closed overlay',
      (tester) async {
    final service = _RecordingChatService();
    final controller = ChatController(chatServiceInterface: service);
    addTearDown(controller.dispose);
    final splash =
        _FakeSplash(_config(inHouseName: 'Sigma Store', temporaryClose: true));
    addTearDown(splash.dispose);
    bool tapped = false;
    final chat = Chat.fromJson({
      'id': 4,
      'message': 'إعلان',
      'admin_id': 0,
      'unseen_message_count': 0,
      'created_at': _recentIso(),
    });

    await _pumpItem(tester,
        chat: chat,
        controller: controller,
        splash: splash,
        callBack: () => tapped = true,
        userTypeIndex: 1);

    expect(find.text('Sigma Store'), findsOneWidget);
    expect(find.text('إعلان'), findsOneWidget);
    expect(find.text('temporary_closed'), findsOneWidget);

    await tester.tap(find.byType(InkWell));
    await tester.pumpAndSettle();
    expect(service.seenCalls, [(0, 'seller')]);
    expect(tapped, isTrue);
  });

  testWidgets('delivery chat shows delivery man name and marks seen as delivery',
      (tester) async {
    final service = _RecordingChatService();
    final controller = ChatController(chatServiceInterface: service);
    addTearDown(controller.dispose);
    final splash = _FakeSplash(_config());
    addTearDown(splash.dispose);
    bool tapped = false;
    final chat = Chat.fromJson({
      'id': 6,
      'message': 'طلبك في الطريق',
      'delivery_man_id': 9,
      'unseen_message_count': 1,
      'created_at': _recentIso(),
      'delivery_man': {
        'id': 9,
        'f_name': 'كريم',
        'l_name': 'محمد',
        'country_code': '+20',
        'phone': '100',
        'image_full_url': {
          'key': 'k',
          'path': 'https://example.test/delivery.png',
          'status': 200,
        },
      },
    });

    await _pumpItem(tester,
        chat: chat,
        controller: controller,
        splash: splash,
        callBack: () => tapped = true);

    expect(find.text('كريم محمد'), findsOneWidget);
    expect(find.text('طلبك في الطريق'), findsOneWidget);
    expect(find.text('1'), findsOneWidget);

    await tester.tap(find.byType(InkWell));
    await tester.pumpAndSettle();
    expect(service.seenCalls, [(9, 'delivery-man')]);
    expect(tapped, isTrue);
  });

  testWidgets('missing seller account shows error snackbar and skips callback',
      (tester) async {
    final service = _RecordingChatService();
    final controller = ChatController(chatServiceInterface: service);
    addTearDown(controller.dispose);
    final splash = _FakeSplash(_config());
    addTearDown(splash.dispose);
    bool tapped = false;
    final chat = Chat.fromJson({
      'id': 5,
      'message': 'قديم',
      'seller_id': 5,
      'unseen_message_count': 0,
      'created_at': _recentIso(),
    });

    await _pumpItem(tester,
        chat: chat,
        controller: controller,
        splash: splash,
        callBack: () => tapped = true,
        userTypeIndex: 1,
        key: navigatorKey);

    expect(find.text('Shop not found'), findsOneWidget);
    await tester.tap(find.byType(InkWell));
    await tester.pump();
    expect(tapped, isFalse);
    expect(service.seenCalls, [(5, 'seller')]);
    expect(find.text('user_account_was_deleted'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
  });

  testWidgets('seller on vacation shows closed overlay', (tester) async {
    final controller =
        ChatController(chatServiceInterface: _RecordingChatService());
    addTearDown(controller.dispose);
    final splash = _FakeSplash(_config());
    addTearDown(splash.dispose);
    final chat = Chat.fromJson({
      'id': 7,
      'message': 'نحن في إجازة',
      'seller_id': 5,
      'unseen_message_count': 0,
      'created_at': _recentIso(),
      'seller_info': {
        'shops': [
          {
            'id': 1,
            'seller_id': 5,
            'name': 'صيدلية الإجازة',
            'temporary_close': false,
            'vacation_status': true,
            'vacation_start_date': '2026-01-01 00:00:00',
            'vacation_end_date': '2030-01-01 00:00:00',
          }
        ]
      },
    });

    await _pumpItem(tester,
        chat: chat,
        controller: controller,
        splash: splash,
        callBack: () {},
        userTypeIndex: 1);

    expect(find.text('صيدلية الإجازة'), findsOneWidget);
    expect(find.text('close'), findsOneWidget);
    expect(find.text('temporary_closed'), findsNothing);
  });
}
