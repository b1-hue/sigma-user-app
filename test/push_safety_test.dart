import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_sixvalley_ecommerce/push_notification/notification_helper.dart';
import 'package:flutter_sixvalley_ecommerce/push_notification/models/notification_body.dart';

void main() {
  test('background handler accepts data without a notification', () async {
    await myBackgroundMessageHandler(const RemoteMessage(data: {'type': 'order'}));
  });

  test('silent push does not try to render a missing body', () async {
    await NotificationHelper.showNotification(const RemoteMessage(data: {'image': 42}),
        FlutterLocalNotificationsPlugin(), false);
  });

  test('malformed metadata cannot crash notification parsing', () {
    final body = NotificationBody.fromJson({
      'order_id': '42',
      'message_key': [],
      'type': {},
    });
    expect(body.orderId, 42);
    expect(body.type, isNull);
    expect(body.messageKey, isNull);
  });

  test('handlers keep private payloads out of diagnostics', () {
    final source = File('lib/push_notification/notification_helper.dart').readAsStringSync();
    for (final value in ['message.toMap()', 'print(e)', 'print("onBackground:',
      'debugPrint("onBackground:', 'log("==Payload', 'message.notification!.title!']) {
      expect(source.contains(value), isFalse, reason: value);
    }
  });

  test('restock with no valid product opens notifications', () {
    final invalid = NotificationHelper.convertNotification({
      'type': 'product_restock_update', 'product_id': 'bad'});
    expect(invalid.type, 'notification');
    final valid = NotificationHelper.convertNotification({
      'type': 'product_restock_update', 'product_id': 42});
    expect(valid.productId, '42');
  });

  test('cold start never dereferences a missing order identifier', () {
    for (final value in [null, -1, 'bad', 0]) {
      final body = NotificationBody.fromJson({'type': 'order', 'order_id': value});
      expect(body.type, 'notification');
      expect(body.orderId, isNull);
    }
  });
}
