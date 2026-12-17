import 'dart:io';

import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_sixvalley_ecommerce/data/model/api_response.dart';
import 'package:flutter_sixvalley_ecommerce/features/chat/controllers/chat_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/chat/domain/models/chat_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/chat/domain/models/media_file_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/chat/domain/services/chat_service_interface.dart';
import 'package:flutter_sixvalley_ecommerce/features/splash/controllers/splash_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/splash/domain/models/config_model.dart';
import 'package:flutter_sixvalley_ecommerce/main.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

class _FakeChatService implements ChatServiceInterface {
  final List<(String, int)> chatListCalls = [];
  Future<ApiResponseModel> Function(String type, int offset)? onGetChatList;
  Future<ApiResponseModel> Function(String type, String search)? onSearchChat;
  Future<ApiResponseModel> Function(String type, int? id, int offset)?
      onGetMessageList;
  Future<ApiResponseModel> Function(int id, String type)? onSeenMessage;
  Future<dynamic> Function(
          dynamic body, String type, List<XFile?> file, List<PlatformFile>? platformFile)?
      onSendMessage;

  @override
  Future<dynamic> getChatList(String type, int offset) {
    chatListCalls.add((type, offset));
    return onGetChatList!(type, offset);
  }

  @override
  Future<dynamic> searchChat(String type, String search) =>
      onSearchChat!(type, search);

  @override
  Future<dynamic> getMessageList(String type, int? id, int offset) =>
      onGetMessageList!(type, id, offset);

  @override
  Future<dynamic> seenMessage(int id, String type) =>
      onSeenMessage!(id, type);

  @override
  Future<dynamic> sendMessage(dynamic messageBody, String type,
          List<XFile?> file, List<PlatformFile>? platformFile) =>
      onSendMessage!(messageBody, type, file, platformFile);
}

class _FakeSplash extends Fake
    with ChangeNotifier
    implements SplashController {
  _FakeSplash(this.configModel);

  @override
  final ConfigModel? configModel;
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

Map<String, dynamic> _chatJson(int id, String message) => {
      'id': id,
      'message': message,
      'seller_id': 5,
      'created_at': '2026-12-17T10:00:00Z',
    };

ApiResponseModel _chatListResponse({
  required List<Map<String, dynamic>> chats,
  int total = 2,
  String offset = '1',
}) {
  return ApiResponseModel.withSuccess(_response('/chat', {
    'total_size': total,
    'limit': '10',
    'offset': offset,
    'chat': chats,
  }));
}

Future<void> _pumpSplashHost(
    WidgetTester tester, SplashController splash) async {
  await tester.pumpWidget(
    ChangeNotifierProvider<SplashController>.value(
      value: splash,
      child: MaterialApp(
        navigatorKey: navigatorKey,
        home: const Scaffold(body: SizedBox()),
      ),
    ),
  );
}

void main() {
  test('getChatList without userType requests delivery-man and stores chatModel',
      () async {
    final service = _FakeChatService();
    service.onGetChatList = (type, offset) async => _chatListResponse(chats: [
          _chatJson(1, 'a'),
          _chatJson(2, 'b'),
        ]);
    final controller = ChatController(chatServiceInterface: service);
    addTearDown(controller.dispose);
    controller.deliverymanChatModel = ChatModel(totalSize: 99);
    int notifications = 0;
    controller.addListener(() => notifications++);

    await controller.getChatList(1);

    expect(service.chatListCalls, [('delivery-man', 1)]);
    expect(controller.chatModel!.totalSize, 2);
    expect(controller.chatModel!.chat!.map((c) => c.id), [1, 2]);
    expect(controller.deliverymanChatModel!.totalSize, 99);
    expect(notifications, 3);
  });

  test('getChatList explicit userType stores matching model and resets only it',
      () async {
    final service = _FakeChatService();
    service.onGetChatList = (type, offset) async => _chatListResponse(chats: [
          _chatJson(10, type),
        ]);

    final delivery = ChatController(chatServiceInterface: service);
    addTearDown(delivery.dispose);
    delivery.chatModel = ChatModel(totalSize: 77);
    delivery.deliverymanChatModel = ChatModel(totalSize: 88);
    int deliveryNotifications = 0;
    delivery.addListener(() => deliveryNotifications++);

    await delivery.getChatList(1, userType: 0);
    expect(service.chatListCalls.last, ('delivery-man', 1));
    expect(delivery.deliverymanChatModel!.chat!.single.message, 'delivery-man');
    expect(delivery.chatModel!.totalSize, 77);
    expect(deliveryNotifications, 2);

    service.chatListCalls.clear();
    final seller = ChatController(chatServiceInterface: service);
    addTearDown(seller.dispose);
    seller.chatModel = ChatModel(totalSize: 77);
    seller.deliverymanChatModel = ChatModel(totalSize: 88);
    int sellerNotifications = 0;
    seller.addListener(() => sellerNotifications++);

    await seller.getChatList(1, userType: 1);
    expect(service.chatListCalls, [('seller', 1)]);
    expect(seller.chatModel!.chat!.single.message, 'seller');
    expect(seller.chatModel!.totalSize, 2);
    expect(seller.deliverymanChatModel!.totalSize, 88);
    expect(sellerNotifications, 2);
  });

  test('getChatList appends next page and updates offset and total size',
      () async {
    final service = _FakeChatService();
    service.onGetChatList = (type, offset) async {
      if (offset == 1) {
        return _chatListResponse(chats: [_chatJson(1, 'a')], total: 2);
      }
      return _chatListResponse(
          chats: [_chatJson(2, 'b'), _chatJson(3, 'c')], total: 5, offset: '2');
    };
    final controller = ChatController(chatServiceInterface: service);
    addTearDown(controller.dispose);
    await controller.getChatList(1);
    int notifications = 0;
    controller.addListener(() => notifications++);

    await controller.getChatList(2);

    expect(service.chatListCalls, [('delivery-man', 1), ('delivery-man', 2)]);
    expect(controller.chatModel!.chat!.map((c) => c.id), [1, 2, 3]);
    expect(controller.chatModel!.offset, '2');
    expect(controller.chatModel!.totalSize, 5);
    expect(notifications, 2);

    controller.deliverymanChatModel = ChatModel(
      totalSize: 1,
      limit: '10',
      offset: '1',
      chat: [Chat.fromJson(_chatJson(1, 'a'))],
    );
    service.onGetChatList = (type, offset) async =>
        _chatListResponse(chats: [_chatJson(4, 'd')], total: 3, offset: '2');
    await controller.getChatList(2, userType: 0);
    expect(controller.deliverymanChatModel!.chat!.map((c) => c.id), [1, 4]);
    expect(controller.deliverymanChatModel!.offset, '2');
    expect(controller.deliverymanChatModel!.totalSize, 3);

    final empty = ChatController(chatServiceInterface: service);
    addTearDown(empty.dispose);
    service.onGetChatList = (type, offset) async =>
        ApiResponseModel.withSuccess(_response('/chat', {'total_size': 1}));
    await empty.getChatList(2, userType: 1);
    expect(empty.chatModel, isNull);
  });

  test('getChatList error keeps existing model and notifies', () async {
    final service = _FakeChatService();
    service.onGetChatList = (type, offset) async =>
        ApiResponseModel.withError('boom',
            responseValue: _response('/chat', {}, statusCode: 500));
    final controller = ChatController(chatServiceInterface: service);
    addTearDown(controller.dispose);
    controller.chatModel = ChatModel(totalSize: 42);
    int notifications = 0;
    controller.addListener(() => notifications++);

    await controller.getChatList(2, userType: 1);

    expect(controller.chatModel!.totalSize, 42);
    expect(service.chatListCalls, [('seller', 2)]);
    expect(notifications, 2);
  });

  testWidgets('pickMultipleMedia removes media and recalculates limits',
      (tester) async {
    final tempDir = Directory.systemTemp.createTempSync('chat_ctrl_test_');
    addTearDown(() {
      if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
    });
    final splash = _FakeSplash(ConfigModel(
        systemGeneralFileUploadMaxSize: 10, systemImageFileUploadMaxSize: 2));
    addTearDown(splash.dispose);
    await _pumpSplashHost(tester, splash);
    final controller =
        ChatController(chatServiceInterface: _FakeChatService());
    addTearDown(controller.dispose);
    MediaFileModel model(int i) => MediaFileModel(
        file: null, thumbnailPath: 'thumb-$i', isVideo: false);

    controller.pickedMediaStored = [model(1), model(2)];
    int notifications = 0;
    controller.addListener(() => notifications++);

    controller.pickMultipleMedia(true, index: 0);
    await tester.pump();
    expect(controller.pickedMediaStored, hasLength(1));
    expect(controller.pickedMediaStored!.single.thumbnailPath, 'thumb-2');
    expect(controller.pickedFIleCrossMaxLength, isFalse);
    expect(controller.pickedFIleCrossMaxLimit, isFalse);
    expect(notifications, 1);

    controller.pickedMediaStored =
        List<MediaFileModel>.generate(6, (i) => model(i));
    controller.pickMultipleMedia(true);
    await tester.pump();
    expect(controller.pickedMediaStored, hasLength(6));
    expect(controller.pickedFIleCrossMaxLength, isTrue);
    expect(controller.pickedFIleCrossMaxLimit, isFalse);

    controller.pickMultipleMedia(true, index: 0);
    await tester.pump();
    expect(controller.pickedMediaStored, hasLength(5));
    expect(controller.pickedFIleCrossMaxLength, isFalse);
    expect(tempDir.existsSync(), isTrue);
  });

  testWidgets('pickMultipleMedia camera branch ignores cancelled picker image',
      (tester) async {
    const channel = MethodChannel('plugins.flutter.io/image_picker');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async => null);
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
    });
    final splash = _FakeSplash(ConfigModel(
        systemGeneralFileUploadMaxSize: 10, systemImageFileUploadMaxSize: 2));
    addTearDown(splash.dispose);
    await _pumpSplashHost(tester, splash);
    final controller =
        ChatController(chatServiceInterface: _FakeChatService());
    addTearDown(controller.dispose);
    controller.pickedMediaStored = [];
    int notifications = 0;
    controller.addListener(() => notifications++);

    controller.pickMultipleMedia(false, openCamera: true);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(controller.pickedMediaStored, isEmpty);
    expect(controller.pickedFIleCrossMaxLength, isFalse);
    expect(controller.pickedFIleCrossMaxLimit, isFalse);
    expect(notifications, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('multiDownload reports failures through snackbar', (tester) async {
    const pathChannel = MethodChannel('plugins.flutter.io/path_provider');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(pathChannel, (call) async => null);
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(pathChannel, null);
    });
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: navigatorKey,
        home: const Scaffold(body: SizedBox()),
      ),
    );
    final controller =
        ChatController(chatServiceInterface: _FakeChatService());
    addTearDown(controller.dispose);

    final future = controller.multiDownload(const [], 'files.zip');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Preparing download...'), findsOneWidget);
    await future;
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Failed to download files'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
