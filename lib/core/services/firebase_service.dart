import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import '../routes/app_routes.dart';
import 'notification_service.dart';

/// Shared navigation for known FCM / local-notification payloads.
class NotificationNavigation {
  NotificationNavigation._();

  static const goQrPayload = 'GOQR';

  /// Routes only known payload contracts. Unknown values are ignored safely.
  static void openByPayload(String? payload) {
    if (payload == null || payload.isEmpty) {
      return;
    }

    if (payload == goQrPayload) {
      if (Get.currentRoute != AppRoutes.otherQr) {
        Get.toNamed(AppRoutes.otherQr);
      }
    }
  }
}

class FirebaseService extends GetxService {
  bool _permissionRequestedThisSession = false;

  Future<FirebaseService> init() async {
    // Widget tests / hosts without Firebase.initializeApp skip messaging setup.
    if (Firebase.apps.isEmpty) {
      return this;
    }

    await requestNotificationPermissionIfNeeded();
    await _setupMessaging();
    _listenForTokenRefresh();
    return this;
  }

  /// Requests notification permission once per session when still undetermined.
  /// Safe on pre-Android-13 devices (no-op / granted by default).
  Future<void> requestNotificationPermissionIfNeeded() async {
    if (Firebase.apps.isEmpty) {
      return;
    }

    final messaging = FirebaseMessaging.instance;
    final current = await messaging.getNotificationSettings();

    if (current.authorizationStatus == AuthorizationStatus.authorized ||
        current.authorizationStatus == AuthorizationStatus.provisional) {
      return;
    }

    if (current.authorizationStatus == AuthorizationStatus.denied) {
      // Permanently / previously denied — do not re-prompt this session.
      return;
    }

    if (_permissionRequestedThisSession) {
      return;
    }

    _permissionRequestedThisSession = true;

    await messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    await NotificationService.requestAndroidNotificationsPermission();
  }

  Future<void> _setupMessaging() async {
    final initialMessage = await FirebaseMessaging.instance.getInitialMessage();
    if (initialMessage != null) {
      _openWhenNavigatorReady(initialMessage.data['_id']);
    }

    FirebaseMessaging.onMessage.listen((message) {
      if (message.notification != null) {
        NotificationService.createAndDisplayNotification(message);
      }
    });

    FirebaseMessaging.onMessageOpenedApp.listen((message) {
      NotificationNavigation.openByPayload(message.data['_id']);
    });
  }

  void _openWhenNavigatorReady(String? payload) {
    void open() => NotificationNavigation.openByPayload(payload);
    if (Get.key.currentState != null) {
      open();
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => open());
  }

  void _listenForTokenRefresh() {
    // Tokens are handled locally only — no app backend registration exists.
    FirebaseMessaging.instance.onTokenRefresh.listen((_) {
      // Intentionally no token logging and no remote upload.
    });
  }

  Future<String?> getDeviceToken() async {
    if (Firebase.apps.isEmpty) {
      return null;
    }
    return FirebaseMessaging.instance.getToken();
  }
}
