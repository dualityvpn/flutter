import 'dart:io';

import 'package:duality/core/services/fcm/notification_service.dart';
import 'package:duality/core/services/logger/logger_service.dart';
import 'package:injectable/injectable.dart';

/// The one place that picks push notifications for the platform the app runs on.
@module
abstract class NotificationServiceModule {
  @Singleton(env: [Environment.dev, Environment.prod])
  NotificationService notificationService(LoggerService loggerService) =>
      Platform.isWindows ? const NoNotificationService() : FirebaseNotificationService(loggerService);
}
