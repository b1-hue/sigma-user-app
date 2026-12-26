import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_sixvalley_ecommerce/common/basewidget/custom_image_widget.dart';
import 'package:flutter_sixvalley_ecommerce/data/model/image_full_url.dart';
import 'package:flutter_sixvalley_ecommerce/features/chat/controllers/chat_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/chat/domain/models/chat_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/chat/domain/models/message_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/chat/domain/services/chat_service_interface.dart';
import 'package:flutter_sixvalley_ecommerce/features/chat/widgets/message_bubble_widget.dart';
import 'package:flutter_sixvalley_ecommerce/features/splash/controllers/splash_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/splash/domain/models/config_model.dart';
import 'package:flutter_sixvalley_ecommerce/localization/controllers/localization_controller.dart';
import 'package:flutter_sixvalley_ecommerce/theme/controllers/theme_controller.dart';
import 'package:provider/provider.dart';

class _NoopChatService implements ChatServiceInterface {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeLocalization extends Fake
    with ChangeNotifier
    implements LocalizationController {
  @override
  bool get isLtr => true;
}

class _FakeTheme extends Fake with ChangeNotifier implements ThemeController {
  @override
  bool get darkTheme => false;
}

class _FakeSplash extends Fake
    with ChangeNotifier
    implements SplashController {
  @override
  ConfigModel? get configModel => ConfigModel();
}

class _ThumbnailChatController extends Fake
    with ChangeNotifier
    implements ChatController {
  final Completer<String?> thumbnail = Completer<String?>();

  @override
  bool isVideoExtension(String path) => true;

  @override
  Future<String?> generateThumbnail(String filePath) => thumbnail.future;
}

Widget _host({
  required Message message,
  Message? previous,
  Message? next,
  required ChatController controller,
  _FakeLocalization? localization,
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<ChatController>.value(value: controller),
      ChangeNotifierProvider<LocalizationController>.value(
          value: localization ?? _FakeLocalization()),
      ChangeNotifierProvider<ThemeController>.value(value: _FakeTheme()),
      ChangeNotifierProvider<SplashController>.value(value: _FakeSplash()),
    ],
    child: MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: MessageBubbleWidget(
            message: message,
            previous: previous,
            next: next,
          ),
        ),
      ),
    ),
  );
}

SellerInfo _sellerInfo() => SellerInfo(shops: [
      Shops(
        id: 1,
        sellerId: 5,
        name: 'صيدلية النور',
        imageFullUrl: ImageFullUrl(
          key: 'k',
          path: 'https://example.test/shop.png',
          status: 200,
        ),
      )
    ]);

void main() {
  testWidgets('customer text bubble shows text, no avatar, toggles time on tap',
      (tester) async {
    final controller = ChatController(chatServiceInterface: _NoopChatService());
    addTearDown(controller.dispose);
    final message = Message(
      id: 7,
      message: 'مرحبا',
      sentByCustomer: true,
      createdAt: '2026-12-17T10:00:00.000',
    );

    await tester.pumpWidget(_host(message: message, controller: controller));
    await tester.pump();

    expect(find.text('مرحبا'), findsOneWidget);
    expect(find.byType(CustomImageWidget), findsNothing);
    expect(find.byType(MediaGridWidget), findsNothing);
    expect(tester.getSize(find.byType(AnimatedContainer)).height, 0.0);

    await tester.tap(find.text('مرحبا'));
    await tester.pumpAndSettle();
    expect(controller.onMessageTimeShowID, '7');
    expect(tester.getSize(find.byType(AnimatedContainer)).height, 25.0);
    final shownTime = controller.getOnPressChatTime(message)!;
    expect(find.text(shownTime), findsOneWidget);

    await tester.tap(find.text('مرحبا'));
    await tester.pumpAndSettle();
    expect(controller.onMessageTimeShowID, isEmpty);
    expect(tester.getSize(find.byType(AnimatedContainer)).height, 0.0);
  });

  testWidgets('seller message shows avatar and groups same-sender bubbles',
      (tester) async {
    final controller = ChatController(chatServiceInterface: _NoopChatService());
    addTearDown(controller.dispose);
    final message = Message(
      id: 8,
      message: 'رسالة',
      sentByCustomer: false,
      sentBySeller: true,
      createdAt: '2026-12-17T10:00:00.000',
      sellerInfo: _sellerInfo(),
    );

    await tester.pumpWidget(_host(message: message, controller: controller));
    controller.setUserTypeIndex(tester.element(find.byType(Scaffold)), 1);
    await tester.pump();

    expect(find.text('رسالة'), findsOneWidget);
    expect(find.byType(CustomImageWidget), findsOneWidget);
    var container = tester.widget<Container>(find
        .ancestor(of: find.text('رسالة'), matching: find.byType(Container))
        .first);
    expect((container.decoration as BoxDecoration).borderRadius,
        BorderRadius.circular(25));

    final previous = Message(
      id: 6,
      message: 'رسالة سابقة',
      sentByCustomer: false,
      sentBySeller: true,
      createdAt: '2026-12-17T09:45:00.000',
      sellerInfo: _sellerInfo(),
    );
    await tester.pumpWidget(_host(
      message: message,
      previous: previous,
      controller: controller,
    ));
    await tester.pump();

    expect(find.byType(CustomImageWidget), findsNothing);
    container = tester.widget<Container>(find
        .ancestor(of: find.text('رسالة'), matching: find.byType(Container))
        .first);
    expect(
        (container.decoration as BoxDecoration).borderRadius,
        const BorderRadius.only(
          topLeft: Radius.circular(25),
          bottomLeft: Radius.circular(5),
          topRight: Radius.circular(25),
          bottomRight: Radius.circular(25),
        ));
  });

  testWidgets('media and file attachments render their grids and file details',
      (tester) async {
    final controller = ChatController(chatServiceInterface: _NoopChatService());
    addTearDown(controller.dispose);
    final message = Message(
      id: 9,
      sentByCustomer: true,
      createdAt: '2026-12-17T10:00:00.000',
      attachment: [
        Attachment(type: 'media', path: 'https://example.test/a.png'),
        Attachment(type: 'media', path: 'https://example.test/b.png'),
        Attachment(
            type: 'file', key: 'report.pdf', path: '/tmp/report.pdf', size: '2 MB'),
      ],
    );

    await tester.pumpWidget(_host(message: message, controller: controller));
    await tester.pump();

    expect(find.byType(MediaGridWidget), findsOneWidget);
    expect(find.text('report.pdf'), findsOneWidget);
    expect(find.text('2 MB'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('media grid does not call setState after being disposed',
      (tester) async {
    final controller = _ThumbnailChatController();
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<ChatController>.value(value: controller),
          ChangeNotifierProvider<LocalizationController>.value(
              value: _FakeLocalization()),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: MediaGridWidget(
              images: [Attachment(type: 'media', path: 'clip.mp4')],
              isMe: true,
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    await tester.pumpWidget(const SizedBox());
    controller.thumbnail.complete('/tmp/thumb.png');
    await tester.pump();

    expect(tester.takeException(), isNull);
  });
}
