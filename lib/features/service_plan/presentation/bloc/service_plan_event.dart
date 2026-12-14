part of 'service_plan_bloc.dart';

@freezed
abstract class ServicePlanEvent with _$ServicePlanEvent {
  const factory ServicePlanEvent.init() = _ServicePlanInitEvent;

  const factory ServicePlanEvent.noInternet() = _ServicePlanNoInternetEvent;

  const factory ServicePlanEvent.hasInternet() = _ServicePlanHasInternetEvent;

  const factory ServicePlanEvent.switchMessage() = _ServicePlanSwitchMessageEvent;

  const factory ServicePlanEvent.changeRequestConfig(ConfigRequestEntity requestConfig) =
      _ServicePlanChangeRequestConfigEvent;

  const factory ServicePlanEvent.changeRoutingPage(AppRoutes route) = _ServicePlanChangeRoutingPageEvent;

  const factory ServicePlanEvent.connect() = _ServicePlanConnectEvent;

  const factory ServicePlanEvent.disconnect() = _ServicePlanDisconnectEvent;

  const factory ServicePlanEvent.updateConnectionTimer() = _ServicePlanUpdateConnectionTimerEvent;

  const factory ServicePlanEvent.hideAcceptVpnPrivacyPolicy() = _ServicePlanHideAcceptVpnPrivacyPolicyEvent;

  const factory ServicePlanEvent.updateSubscriptionInfo() = _UpdateSubscriptionInfoEvent;

  /// The tunnel changed its state on its own or after a request (from [VPNInteractor]).
  const factory ServicePlanEvent.vpnStatusChanged(ConnectionStatus status) = _ServicePlanVpnStatusChangedEvent;
}
