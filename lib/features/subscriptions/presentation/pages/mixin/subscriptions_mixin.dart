part of 'package:duality/features/subscriptions/presentation/pages/subscriptions_page.dart';

mixin SubscriptionsMixin on State<SubscriptionsPage> {
  final double horizontalPaddingValue = 16.0;

  late final SubscriptionsBloc _bloc;

  @override
  void initState() {
    super.initState();
    _bloc = context.read<SubscriptionsBloc>();
  }

  void selectPurchase(AdaptyPaywallProduct product) => _bloc.add(SubscriptionsEvent.selectPurchase(product));

  void changeSubscriptionPeriodType(ServicePlanPeriodType type) =>
      _bloc.add(SubscriptionsEvent.selectSubscriptionsPeriodType(type));

  void buy(AdaptyPaywallProduct product) => _bloc.add(SubscriptionsEvent.buy(product));

  void retryLoadProducts() => _bloc.add(const SubscriptionsEvent.loadProducts());

  void listener(BuildContext context, SubscriptionsState state) {
    switch (state.notice) {
      case SubscriptionsNotice.purchaseFailed:
        context.showError(S.current.subscriptionErrorPaymentFailed);
        break;
      case SubscriptionsNotice.purchasePending:
        context.showError(S.current.subscriptionsPurchasePending);
        break;
      case null:
        context.goNamed(AppRoutes.main.name);
        break;
    }
  }

  bool listenWhen(SubscriptionsState previous, SubscriptionsState current) =>
      (previous.shouldUpdateProfile != current.shouldUpdateProfile && current.shouldUpdateProfile) ||
      (previous.notice != current.notice && current.notice != null);
}
