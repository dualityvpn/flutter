import 'dart:developer';

import 'package:duality/core/services/logger/logger_service.dart';
import 'package:duality/core/services/fcm/model/push_notification_item.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:stream_transform/stream_transform.dart';

/// Push notifications of the platform. `NotificationServiceModule` picks the implementation:
/// Firebase Cloud Messaging on Android, [NoNotificationService] on Windows.
abstract interface class NotificationService {
  Future<void> deleteToken();

  Future<String?> getToken();

  Future<void> initialize();

  Future<bool> requestPermission();

  Stream<PushNotificationItem> get foregroundStream;

  Stream<PushNotificationItem> get onOpenedStream;

  Future<PushNotificationItem?> getInitialPush();

  Future<void> unsubscribeFromTopic({required String topic});
}

/// Firebase Cloud Messaging (Android).
class FirebaseNotificationService implements NotificationService {
  final LoggerService _loggerService;

  FirebaseNotificationService(this._loggerService);

  bool _isRequestingPermission = false;

  @override
  Future<void> deleteToken() async {
    try {
      await FirebaseMessaging.instance.deleteToken();
    } on Object catch (e, s) {
      _loggerService.handle(e, stackTrace: s);
    }
  }

  @override
  Future<String?> getToken() async {
    try {
      log('🔔 NotificationService: Calling FirebaseMessaging.instance.getToken()...');
      return FirebaseMessaging.instance.getToken();
    } on Object catch (e, s) {
      _loggerService.handle(e, stackTrace: s);
    }
    return null;
  }

  @override
  Future<void> initialize() async {
    await FirebaseMessaging.instance.setForegroundNotificationPresentationOptions(
      alert: true,
      badge: true,
      sound: true,
    );
  }

  @override
  Future<bool> requestPermission() async {
    // Prevent duplicate permission requests
    if (_isRequestingPermission) {
      log('⚠️ NotificationService: Permission request already in progress, skipping...');
      return false;
    }

    try {
      _isRequestingPermission = true;
      final settings = await FirebaseMessaging.instance.requestPermission();

      return settings.authorizationStatus == AuthorizationStatus.authorized ||
          settings.authorizationStatus == AuthorizationStatus.provisional;
    } finally {
      _isRequestingPermission = false;
    }
  }

  @override
  Stream<PushNotificationItem> get foregroundStream {
    log('🔔 NotificationService: Setting up foregroundStream listener');
    return FirebaseMessaging.onMessage
        .map((message) {
          log('🔔 NotificationService: Received foreground message: ${message.messageId}');
          log('🔔 NotificationService: Data: ${message.data}');
          log('🔔 NotificationService: Notification: ${message.notification?.title}');
          return PushNotificationItem.fromRemoteMessage(message);
        })
        .whereNotNull()
        .asBroadcastStream();
  }

  @override
  Stream<PushNotificationItem> get onOpenedStream => FirebaseMessaging.onMessageOpenedApp
      .map(PushNotificationItem.fromRemoteMessage)
      .whereNotNull()
      .asBroadcastStream();

  @override
  Future<PushNotificationItem?> getInitialPush() async {
    final message = await FirebaseMessaging.instance.getInitialMessage();

    if (message != null) {
      return PushNotificationItem.fromRemoteMessage(message);
    }

    return null;
  }

  @override
  Future<void> unsubscribeFromTopic({required String topic}) async {
    await FirebaseMessaging.instance.unsubscribeFromTopic(topic);
  }
}

/// No push notifications: Firebase Cloud Messaging has no Windows SDK. Every call answers as
/// a platform without notifications would, so the steps after sign-in complete.
class NoNotificationService implements NotificationService {
  const NoNotificationService();

  @override
  Future<void> deleteToken() async {}

  @override
  Future<String?> getToken() async => null;

  @override
  Future<void> initialize() async {}

  @override
  Future<bool> requestPermission() async => false;

  @override
  Stream<PushNotificationItem> get foregroundStream => const Stream.empty();

  @override
  Stream<PushNotificationItem> get onOpenedStream => const Stream.empty();

  @override
  Future<PushNotificationItem?> getInitialPush() async => null;

  @override
  Future<void> unsubscribeFromTopic({required String topic}) async {}
}
