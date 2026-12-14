/// Base class for handling different types of push notifications
/// Based on iOS DualityNotificationKey enum
abstract class PushNotificationType {
  const PushNotificationType();

  /// Factory method to create from notification data
  factory PushNotificationType.fromNotificationData(Map<String, dynamic> data) {
    try {
      final key = data['key'] as String?;

      if (key == null) {
        return UnknownNotification(key: 'null_key');
      }

      switch (key) {
        case 'remoteUpdate':
          final endpoint = data['endpoint'] as String?;
          if (endpoint == null) {
            return UnknownNotification(key: 'remoteUpdate_missing_endpoint');
          }
          return RemoteUpdateNotification(endpoint: endpoint);

        case 'accountSuspended':
          return const AccountSuspendedNotification();

        case 'accountUpdated':
          return const AccountUpdatedNotification();

        case 'limitUpdated':
          return const LimitUpdatedNotification();

        default:
          return UnknownNotification(key: key);
      }
    } catch (e) {
      return UnknownNotification(key: 'parse_error: $e');
    }
  }
}

/// Remote update notification - updates the API endpoint
class RemoteUpdateNotification extends PushNotificationType {
  final String endpoint;

  const RemoteUpdateNotification({required this.endpoint});
}

/// Account suspended notification
class AccountSuspendedNotification extends PushNotificationType {
  const AccountSuspendedNotification();
}

/// Account updated notification - triggers profile refresh
class AccountUpdatedNotification extends PushNotificationType {
  const AccountUpdatedNotification();
}

/// Limit updated notification - triggers limits refresh
class LimitUpdatedNotification extends PushNotificationType {
  const LimitUpdatedNotification();
}

/// Unknown notification type
class UnknownNotification extends PushNotificationType {
  final String key;

  const UnknownNotification({required this.key});
}
