import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_sixvalley_ecommerce/common/basewidget/demo_reset_dialog_widget.dart';
import 'package:flutter_sixvalley_ecommerce/features/profile/controllers/profile_contrroller.dart';
import 'package:flutter_sixvalley_ecommerce/features/auth/controllers/auth_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/restock/controllers/restock_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/restock/widgets/restock_bottom_sheet.dart';
import 'package:flutter_sixvalley_ecommerce/features/splash/controllers/splash_controller.dart';
import 'package:flutter_sixvalley_ecommerce/helper/route_healper.dart';
import 'package:flutter_sixvalley_ecommerce/main.dart';
import 'package:flutter_sixvalley_ecommerce/push_notification/models/notification_body.dart';
import 'package:flutter_sixvalley_ecommerce/utill/app_constants.dart';
import 'package:path_provider/path_provider.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';

class NotificationHelper {


  static Future<void> initialize(FlutterLocalNotificationsPlugin plugin) async {
    const settings = InitializationSettings(
      android: AndroidInitializationSettings('notification_icon'),
      iOS: DarwinInitializationSettings(),
    );
    await plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
    await plugin.initialize(settings: settings, onDidReceiveNotificationResponse: _tap);
    FirebaseMessaging.onMessage.listen((message) => _receive(message, plugin));
    FirebaseMessaging.onMessageOpenedApp.listen(_opened);
  }

  static void _tap(NotificationResponse response) {
    final raw = response.payload;
    if (raw == null || raw.isEmpty) return;
    try {
      final data = jsonDecode(raw);
      if (data is! Map<String, dynamic>) throw const FormatException();
      _open(NotificationBody.fromJson(data));
    } on FormatException {
      debugPrint('Invalid local notification encoding');
    }
  }

  static void _open(NotificationBody payload) {
    final product = int.tryParse(payload.productId ?? '');
    if (payload.type == 'order') {
      _openOrderNotification(payload);
    } else if (payload.type == 'wallet') {
      RouterHelper.getWalletRoute(action: RouteAction.pushReplacement, isBackButtonExist: true);
    } else if (payload.type == 'customer_package') {
      RouterHelper.getMonthlySubscriptionRoute(action: RouteAction.push);
    } else if (payload.type == 'chatting') {
      RouterHelper.getInboxScreenRoute(
        action: RouteAction.pushReplacement,
        isBackButtonExist: true,
        initIndex: payload.messageKey == 'message_from_delivery_man' ? 0 : 1,
        fromNotification: true,
      );
    } else if (payload.type == 'product_restock_update' && product != null && product > 0) {
      RouterHelper.getProductDetailsRoute(action: RouteAction.pushReplacement,
          productId: product, slug: payload.slug, isNotification: true);
    } else {
      RouterHelper.getNotificationRoute(action: RouteAction.pushReplacement, fromNotification: true);
    }
  }

  static Future<void> _opened(RemoteMessage message) async {
    final context = Get.context;
    if (context == null || !context.mounted || message.data.isEmpty) return;
    if (message.data['type'] == 'maintenance_mode') return _maintenance(context);
    if (message.data['type'] == 'demo_reset') {
      await showDialog(context: context, builder: (_) => const Dialog(
          backgroundColor: Colors.transparent, child: DemoResetDialogWidget()));
      return;
    }
    _open(convertNotification(message.data));
  }

  static Future<void> _maintenance(BuildContext context) async {
    final splash = context.read<SplashController>();
    await splash.initConfig(context, null, null);
    if (!context.mounted) return;
    final maintenance = splash.configModel?.maintenanceModeData;
    if (maintenance?.maintenanceStatus == 1 &&
        maintenance?.selectedMaintenanceSystem?.customerApp == 1) {
      RouterHelper.getMaintenanceRoute(action: RouteAction.pushReplacement);
    } else if (maintenance?.maintenanceStatus == 0 && splash.isMaintenanceModeScreen()) {
      RouterHelper.getDashboardRoute(action: RouteAction.pushReplacement);
    }
  }

  static Future<void> _receive(RemoteMessage message, FlutterLocalNotificationsPlugin plugin) async {
    final context = Get.context;
    final type = message.data['type'];
    if (context != null && context.mounted) {
      if (type == 'maintenance_mode') return _maintenance(context);
      if (type == 'block' && context.read<AuthController>().isLoggedIn()) {
        await context.read<ProfileController>().getUserInfo(context);
      }
      if (type == 'product_restock_update' && context.mounted) {
        final payload = convertNotification(message.data);
        if (payload.type == type) return _restock(context, payload);
      }
    }
    await showNotification(message, plugin, false);
  }

  static Future<void> _restock(BuildContext context, NotificationBody payload) async {
    final restock = context.read<RestockController>();
    if (restock.isBottomSheetOpen) return;
    restock.setBottomSheetOpen(true);
    try {
      await showModalBottomSheet(context: context, isScrollControlled: true,
          backgroundColor: Theme.of(context).primaryColor.withValues(alpha: 0),
          builder: (_) => RestockSheetWidget(notificationBody: payload));
    } finally {
      if (context.mounted) restock.setBottomSheetOpen(false);
    }
  }

  static Future<void> showNotification(RemoteMessage message, FlutterLocalNotificationsPlugin fln, bool data) async {
    if (kIsWeb || Platform.isIOS) return;
    final payload = convertNotification(message.data);
    final notification = data ? null : message.notification;
    final title = notification?.title ?? payload.title;
    final body = notification?.body ?? message.data['body'] ?? message.data['description'];
    if (body is! String || body.isEmpty) return;
    final order = notification?.titleLocKey ?? payload.orderId?.toString();
    final image = notification?.android?.imageUrl ?? payload.image;
    if (image != null && image.isNotEmpty) {
      final url = image.startsWith('http') ? image :
          '${AppConstants.baseUrl}/storage/app/public/notification/$image';
      try {
        await showBigPictureNotificationHiddenLargeIcon(title, body, order, payload, url, fln);
        return;
      } catch (error) {
        debugPrint('Notification image unavailable (${error.runtimeType})');
      }
    }
    await showBigTextNotification(title, body, order, payload, fln);
  }

  static Future<void> showTextNotification(String title, String body, String orderID, NotificationBody? notificationBody, FlutterLocalNotificationsPlugin fln) async {
    const AndroidNotificationDetails androidPlatformChannelSpecifics = AndroidNotificationDetails(
      '6valley', '6valley', playSound: true,
      importance: Importance.max, priority: Priority.max, sound: RawResourceAndroidNotificationSound('notification'),
    );
    const NotificationDetails platformChannelSpecifics = NotificationDetails(android: androidPlatformChannelSpecifics);
    await fln.show(id: 0, title: title, body:  body, notificationDetails: platformChannelSpecifics, payload: notificationBody != null ? jsonEncode(notificationBody.toJson()) : null);
  }

  static Future<void> showBigTextNotification(String? title, String body, String? orderID, NotificationBody? notificationBody, FlutterLocalNotificationsPlugin fln) async {
    BigTextStyleInformation bigTextStyleInformation = BigTextStyleInformation(
      body, htmlFormatBigText: true,
      contentTitle: title, htmlFormatContentTitle: true,
    );
    AndroidNotificationDetails androidPlatformChannelSpecifics = AndroidNotificationDetails(
      '6valley', '6valley', importance: Importance.max,
      styleInformation: bigTextStyleInformation, priority: Priority.max, playSound: true,
      sound: const RawResourceAndroidNotificationSound('notification'),
    );
    NotificationDetails platformChannelSpecifics = NotificationDetails(android: androidPlatformChannelSpecifics);
    await fln.show(id: 0, title: title, body:  body, notificationDetails: platformChannelSpecifics, payload: notificationBody != null ? jsonEncode(notificationBody.toJson()) : null);
  }

  static Future<void> showBigPictureNotificationHiddenLargeIcon(String? title, String? body, String? orderID, NotificationBody? notificationBody, String image, FlutterLocalNotificationsPlugin fln) async {
    final String largeIconPath = await _downloadAndSaveFile(image, 'largeIcon');
    final String bigPicturePath = await _downloadAndSaveFile(image, 'bigPicture');
    final BigPictureStyleInformation bigPictureStyleInformation = BigPictureStyleInformation(
      FilePathAndroidBitmap(bigPicturePath), hideExpandedLargeIcon: true,
      contentTitle: title, htmlFormatContentTitle: true,
      summaryText: body, htmlFormatSummaryText: true,
    );
    final AndroidNotificationDetails androidPlatformChannelSpecifics = AndroidNotificationDetails(
      '6valley', '6valley',
      largeIcon: FilePathAndroidBitmap(largeIconPath), priority: Priority.max, playSound: true,
      styleInformation: bigPictureStyleInformation, importance: Importance.max,
      sound: const RawResourceAndroidNotificationSound('notification'),
    );
    final NotificationDetails platformChannelSpecifics = NotificationDetails(android: androidPlatformChannelSpecifics);
    await fln.show(id: 0, title : title, body: body, notificationDetails: platformChannelSpecifics, payload: notificationBody != null ? jsonEncode(notificationBody.toJson()) : null);
  }

  static Future<String> _downloadAndSaveFile(String url, String fileName) async {
    final Directory directory = await getApplicationDocumentsDirectory();
    final String filePath = '${directory.path}/$fileName';
    final http.Response response = await http.get(Uri.parse(url));
    final File file = File(filePath);
    await file.writeAsBytes(response.bodyBytes);
    return filePath;
  }

  static NotificationBody convertNotification(Map<String, dynamic> data) {
    final result = NotificationBody.fromJson(data);
    if (result.type == 'order' && data['body'] is String) {
      result.messageKey ??= data['body'];
    }
    if (result.type == 'product_restock_update' &&
        (int.tryParse(result.productId ?? '') ?? 0) <= 0) {
      result.type = 'notification';
    }
    return result;
  }

  static void _openOrderNotification(NotificationBody body) {
    if (body.orderId == null) {
      RouterHelper.getNotificationRoute(action: RouteAction.pushReplacement, fromNotification: true);
      return;
    }
    RouterHelper.getOrderDetailsScreenRoute(
      action: RouteAction.pushReplacement,
      orderId: body.orderId!,
      isNotification: true,
    );
  }

}

@pragma('vm:entry-point')
Future<dynamic> myBackgroundMessageHandler(RemoteMessage message) async {
  if (kDebugMode) debugPrint('Customer background notification received');
}
