part of 'subscriptions_bloc.dart';

@freezed
sealed class SubscriptionsState with _$SubscriptionsState {
  const factory SubscriptionsState.initial({
    @Default(false) bool isLoading,
    final AdaptyPaywallProduct? product,
    @Default(ServicePlanPeriodType.monthly) ServicePlanPeriodType servicePlanPeriodType,
    @Default([]) List<AdaptyPaywallProduct> products,
    @Default(false) bool shouldUpdateProfile,
    @Default(false) bool isRedirectingToWeb,
    @Default(false) bool productsLoadFailed,
    final SubscriptionsNotice? notice,
  }) = _Initial;
}

/// One-off message for the user about the last purchase attempt.
enum SubscriptionsNotice {
  purchaseFailed,
  purchasePending,
}
