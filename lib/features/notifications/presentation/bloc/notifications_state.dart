part of 'notifications_bloc.dart';

@freezed
sealed class NotificationsState with _$NotificationsState {
  const factory NotificationsState.initial({
    @Default(false) bool enabled,
  }) = _Initial;
}
