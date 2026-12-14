part of 'subscriptions_bloc.dart';

@freezed
abstract class SubscriptionsEvent with _$SubscriptionsEvent {
  const factory SubscriptionsEvent.loadProducts() = _SubscriptionsLoadProductsEvent;

  const factory SubscriptionsEvent.selectPurchase(AdaptyPaywallProduct product) = _SubscriptionsSelectPurchaseEvent;

  const factory SubscriptionsEvent.selectSubscriptionsPeriodType(ServicePlanPeriodType servicePlanPeriodType) =
      _SubscriptionsselectSubscriptionsPeriodTypeEvent;

  const factory SubscriptionsEvent.buy(AdaptyPaywallProduct product) = _SubscriptionsBuyEvent;
}
