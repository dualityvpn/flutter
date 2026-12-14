import 'package:duality/core/navigation/app_routes.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'app_effect.freezed.dart';

@freezed
class AppEffect with _$AppEffect {
  const factory AppEffect.navigate(AppRoutes route) = Navigate;

  const factory AppEffect.subscribeToPushNotifications() = SubscribeToPushNotifications;
}
