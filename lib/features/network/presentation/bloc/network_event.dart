part of 'network_bloc.dart';

@freezed
class NetworkEvent with _$NetworkEvent {
  const factory NetworkEvent.init() = _NetworkInitEvent;

  const factory NetworkEvent.switchExcludeVpnTraffic() = _NetworkSwitchExcludeVpnTrafficEvent;

  const factory NetworkEvent.switchInternetStatusBar() = _NetworkSwitchInternetStatusBarEvent;
}
