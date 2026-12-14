import 'dart:async';
import 'dart:developer';

import 'package:duality/core/services/fcm/datasources/local/fcm_local_datasource.dart';
import 'package:duality/core/services/fcm/datasources/remote/fcm_remote_datasource.dart';
import 'package:duality/core/services/fcm/model/push_notification_item.dart';
import 'package:duality/core/services/fcm/notification_service.dart';
import 'package:duality/core/services/logger/logger_service.dart';
import 'package:injectable/injectable.dart';

enum PushTopic { common }

@Singleton(
  env: [
    Environment.dev,
    Environment.prod,
  ],
)
class AppFCM {
  final FcmRemoteDatasource _remoteDatasource;
  final FcmLocalDatasource _fcmLocalDatasource;
  final NotificationService _notificationService;
  final LoggerService _loggerService;

  StreamSubscription<PushNotificationItem>? foregroundSubscription;
  StreamSubscription<PushNotificationItem>? onOpenedSubscription;

  AppFCM(
    this._notificationService,
    this._remoteDatasource,
    this._fcmLocalDatasource,
    this._loggerService,
  );

  String? token;

  Future<void> initialize() async {
    await subscribeToPushMessageNotifications();
  }

  Future<void> subscribe(
    Function(PushNotificationItem) onForeground,
    Function(PushNotificationItem) onTap,
  ) async {
    foregroundSubscription = _notificationService.foregroundStream.listen(
      onForeground,
    );
    onOpenedSubscription = _notificationService.onOpenedStream.listen(onTap);
    final initialPush = await _notificationService.getInitialPush();

    if (initialPush != null) {
      onTap(initialPush);
    }
  }

  Future<void> subscribeToPushMessageNotifications() async {
    log('🔔 AppFCM: Requesting push notification permission...');
    final hasPermission = await _notificationService.requestPermission();
    log('🔔 AppFCM: Permission granted: $hasPermission');

    try {
      log('🔔 AppFCM: Getting FCM token...');
      token = await _notificationService.getToken();
      if (token?.isNotEmpty ?? false) {
        log('🔔 AppFCM: FCM token received: ${token!.substring(0, 20)}...');
        log('🔔 AppFCM: Sending token to backend...');
        await _remoteDatasource.sendFirebaseToken(token: token!);
        log('✅ AppFCM: Token sent to backend successfully');
      } else {
        log('⚠️ AppFCM: No FCM token received (token is null or empty)');
      }
    } catch (e, s) {
      _loggerService.handle(e, stackTrace: s);
      log("❌ AppFCM: Firebase ERROR: $e");
    }
  }

  Future<void> unsubscribeNotifications() async {
    for (final topic in PushTopic.values) {
      await _notificationService.unsubscribeFromTopic(topic: topic.name);
    }
    final token = await _notificationService.getToken();
    if (token != null) {
      await _remoteDatasource.deleteFirebaseToken(token: token);
      await _notificationService.deleteToken();
    }
  }

  Future<void> saveEndpoint(String endpoint) async {
    try {
      await _fcmLocalDatasource.saveEndpoint(endpoint);
    } catch (e, s) {
      _loggerService.handle(e, stackTrace: s);
    }
  }

  Future<String?> getEndpoint() async {
    try {
      return await _fcmLocalDatasource.getEndpoint();
    } catch (e, s) {
      _loggerService.handle(e, stackTrace: s);
    }
    return null;
  }

  Future<void> dispose() async {
    foregroundSubscription?.cancel();
    onOpenedSubscription?.cancel();
  }
}
