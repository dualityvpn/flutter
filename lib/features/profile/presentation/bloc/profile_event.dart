part of 'profile_bloc.dart';

@freezed
class ProfileEvent with _$ProfileEvent {
  const factory ProfileEvent.delete() = _ProfileDeleteEvent;

  const factory ProfileEvent.logout() = _ProfileLogoutEvent;

  const factory ProfileEvent.load() = _ProfileLoadEvent;

  const factory ProfileEvent.switchMessage() = _ProfileSwitchMessageEvent;

  /// Refresh profile data from server (triggered by push notification)
  const factory ProfileEvent.refreshProfile() = _RefreshProfileEvent;

  /// Refresh limits data from server (triggered by push notification)
  const factory ProfileEvent.refreshLimits() = _RefreshLimitsEvent;

  /// Mark account as suspended locally (triggered by push notification)
  const factory ProfileEvent.markAccountSuspended() = _MarkAccountSuspendedEvent;
}
