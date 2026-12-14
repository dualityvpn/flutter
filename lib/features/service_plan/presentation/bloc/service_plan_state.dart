part of 'service_plan_bloc.dart';

@freezed
sealed class ServicePlanState with _$ServicePlanState {
  const factory ServicePlanState.initial({
    final Failure? failure,
    @Default(false) bool showMessage,
    @Default(InternetStatus.connected) InternetStatus internetStatus,
    @Default(false) bool isLoading,
    @Default(false) bool showAcceptVpnPrivacyPolicyPage,
    @Default(AppRoutes.routingFirst) routingPage,
    final ConfigRequestEntity? configEntity,
    final LimitsEntity? limits,
    @Default(VpnConnectionType.disconnected) VpnConnectionType vpnConnectionType,
    final VpnConnectionEntity? vpnConnectionEntity,
    final ProfileEntity? profile,
    @Default(false) bool shouldUpdateSubscriptionInfo,
  }) = _Initial;
}
