import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get/get.dart';

import 'firebase_service.dart';

class NotificationService extends GetxService {
  static final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();

  Future<NotificationService> init() async {
    const initializationSettings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
    );

    await _notificationsPlugin.initialize(
      initializationSettings,
      onDidReceiveNotificationResponse: (details) {
        NotificationNavigation.openByPayload(details.payload);
      },
    );
    return this;
  }

  /// Android 13+ POST_NOTIFICATIONS request via local notifications plugin.
  static Future<bool?> requestAndroidNotificationsPermission() async {
    final android = _notificationsPlugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    return android?.requestNotificationsPermission();
  }

  static Future<void> createAndDisplayNotification(
    RemoteMessage message,
  ) async {
    try {
      final id = DateTime.now().millisecondsSinceEpoch ~/ 1000;
      const notificationDetails = NotificationDetails(
        android: AndroidNotificationDetails(
          'myqrpushnotification',
          'myqrpushnotificationchannel',
          importance: Importance.max,
          priority: Priority.high,
          enableVibration: false,
        ),
      );

      await _notificationsPlugin.show(
        id,
        message.notification?.title,
        message.notification?.body,
        notificationDetails,
        payload: message.data['_id'],
      );
    } on Exception {
      // Swallow display failures; never log payload contents.
    }
  }
}

@pragma('vm:entry-point')
Future<void> firebaseBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  // System tray shows notification messages. Do not log payload contents.
}
