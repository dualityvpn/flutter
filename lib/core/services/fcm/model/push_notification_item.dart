import 'dart:convert';

import 'package:equatable/equatable.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

class PushNotificationItem extends Equatable {
  const PushNotificationItem(this.id, {this.title, this.body, this.data});

  final int id;
  final String? title;
  final String? body;
  final Map<String, dynamic>? data;

  @override
  List<Object?> get props => [id, title, body, data];

  static PushNotificationItem? fromRemoteMessage(RemoteMessage message) {
    final notification = message.notification;

    // Handle both notification messages and data-only (silent) messages
    if (notification == null && message.data.isEmpty) {
      return null; // No notification and no data - nothing to process
    }

    return PushNotificationItem(
      notification?.hashCode ?? message.data.hashCode,
      title: notification?.title,
      body: notification?.body,
      data: message.data.isNotEmpty
          ? Map<String, dynamic>.from(message.data)
          : null,
    );
  }

  String toPayload() =>
      jsonEncode({'id': id, 'title': title, 'body': body, 'data': data});
}
