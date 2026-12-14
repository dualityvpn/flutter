import 'package:duality/core/services/fcm/notification_service.dart';
import 'package:flutter_test/flutter_test.dart';

/// Windows has no push notifications: every step after sign-in that touches them completes.
void main() {
  test('every call completes at once and answers as a platform without notifications', () async {
    const service = NoNotificationService();
    await expectLater(service.initialize(), completes);
    expect(await service.requestPermission(), isFalse);
    expect(await service.getToken(), isNull);
    expect(await service.getInitialPush(), isNull);
    await expectLater(service.deleteToken(), completes);
    await expectLater(service.unsubscribeFromTopic(topic: 'all'), completes);
    expect(await service.foregroundStream.isEmpty, isTrue);
    expect(await service.onOpenedStream.isEmpty, isTrue);
  });
}
