import 'package:adapty_flutter/adapty_flutter.dart';
import 'package:collection/collection.dart';
import 'package:duality/core/enums/service_plan_period_type.dart';
import 'package:duality/core/extensions/context_extension.dart';
import 'package:duality/core/extensions/error_display_extension.dart';
import 'package:duality/core/navigation/app_routes.dart';
import 'package:duality/core/theme/app_styles_theme.dart';
import 'package:duality/core/theme/app_themes.dart';
import 'package:duality/core/ui/app_colors.dart';
import 'package:duality/features/shared/presentation/widgets/custom_app_bar.dart';
import 'package:duality/features/shared/presentation/widgets/page_body.dart';
import 'package:duality/features/subscriptions/presentation/bloc/subscriptions_bloc.dart';
import 'package:duality/features/subscriptions/presentation/widgets/custom_segmented_button.dart';
import 'package:duality/features/subscriptions/presentation/widgets/subscription_card_widget.dart';
import 'package:duality/generated/l10n.dart';
import 'package:duality/generated/product_config.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

part 'package:duality/features/subscriptions/presentation/pages/mixin/subscriptions_mixin.dart';

class SubscriptionsPage extends StatefulWidget {
  const SubscriptionsPage({super.key});

  @override
  State<SubscriptionsPage> createState() => _SubscriptionsPageState();
}

class _SubscriptionsPageState extends State<SubscriptionsPage> with SubscriptionsMixin {
  @override
  Widget build(BuildContext context) {
    final AppStylesTheme? styles = context.styles;

    return BlocConsumer<SubscriptionsBloc, SubscriptionsState>(
      listenWhen: listenWhen,
      listener: listener,
      builder: (context, state) {
        final basicOneMonth = state.products.firstWhereOrNull(
          (product) => product.vendorProductId == ConfigProduct.basicMonthly.storeProductId,
        );
        final basicOneYear = state.products.firstWhereOrNull(
          (product) => product.vendorProductId == ConfigProduct.basicYearly.storeProductId,
        );
        final premiumOneMonth = state.products.firstWhereOrNull(
          (product) => product.vendorProductId == ConfigProduct.premiumMonthly.storeProductId,
        );
        final premiumOneYear = state.products.firstWhereOrNull(
          (product) => product.vendorProductId == ConfigProduct.premiumYearly.storeProductId,
        );

        final bool showSubscriptions = basicOneMonth != null || premiumOneMonth != null;

        return Theme(
          data: AppThemes.blackAndWhite,
          child: Scaffold(
            appBar: CustomAppBar(
              title: Text(S.current.subscriptionsTitle),
              leadingColor: AppColors.textBlack,
            ),
            body: PageBody(
              isLoading: state.isLoading,
              child: SingleChildScrollView(
                child: SafeArea(
                  child: Padding(
                    padding: EdgeInsets.all(horizontalPaddingValue),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Shown only once loading has really failed, not while it is still running
                        if (state.productsLoadFailed && !state.isLoading)
                          Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  S.current.subscriptionErrorProductFetchFailed,
                                  textAlign: TextAlign.center,
                                ),
                                TextButton(
                                  onPressed: retryLoadProducts,
                                  child: Text(S.current.commonRetry),
                                ),
                              ],
                            ),
                          ),
                        if (showSubscriptions) ...[
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8.0),
                            child: Text(
                              S.current.settingsSubscriptions,
                              style: styles?.titleLarge.copyWith(
                                fontSize: 20.0,
                                height: 1.2,
                              ),
                            ),
                          ),
                          CustomSegmentedButton<ServicePlanPeriodType>(
                            selectedValue: state.servicePlanPeriodType,
                            onChanged: changeSubscriptionPeriodType,
                          ),
                          const SizedBox(height: 16.0),

                          IntrinsicHeight(
                            child: Row(
                              spacing: 8.0,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (basicOneMonth != null && basicOneYear != null)
                                  Flexible(
                                    child: SubscriptionCardWidget(
                                      isSelected:
                                          state.product?.vendorProductId == ConfigProduct.basicMonthly.storeProductId ||
                                          state.product?.vendorProductId == ConfigProduct.basicYearly.storeProductId,
                                      name: S.current.accountSubscriptionSubscriptionTypeBasic,
                                      price: state.servicePlanPeriodType == ServicePlanPeriodType.monthly
                                          ? basicOneMonth.price.localizedString ?? ''
                                          : basicOneYear.price.localizedString ?? '',
                                      onPressed: () => selectPurchase(
                                        state.servicePlanPeriodType == ServicePlanPeriodType.monthly
                                            ? basicOneMonth
                                            : basicOneYear,
                                      ),
                                      features: [
                                        // Basic is UNLIMITED (config plans.basic
                                        // bandwidthModel=unlimited), same as Premium.
                                        state.servicePlanPeriodType == ServicePlanPeriodType.monthly
                                            ? S.current.subscriptionsPackageUnlimited
                                            : S.current.subscriptionsPackageUnlimited,
                                        S.current.subscriptionsBasicDescription,
                                        S.current.subscriptionsBasicDescription2,
                                        S.current.subscriptionsBasicDescription3,
                                        S.current.subscriptionsFeatureUpTo(ConfigBasicPlan.maxDevices),
                                      ],
                                    ),
                                  ),
                                if (premiumOneMonth != null && premiumOneYear != null)
                                  Flexible(
                                    child: SubscriptionCardWidget(
                                      isSelected:
                                          state.product?.vendorProductId == ConfigProduct.premiumMonthly.storeProductId ||
                                          state.product?.vendorProductId == ConfigProduct.premiumYearly.storeProductId,
                                      name: S.current.commonPremium,
                                      price: state.servicePlanPeriodType == ServicePlanPeriodType.monthly
                                          ? premiumOneMonth.price.localizedString ?? ''
                                          : premiumOneYear.price.localizedString ?? '',
                                      onPressed: () => selectPurchase(
                                        state.servicePlanPeriodType == ServicePlanPeriodType.monthly
                                            ? premiumOneMonth
                                            : premiumOneYear,
                                      ),
                                      features: [
                                        // Premium is UNLIMITED (config plans.premium
                                        // bandwidthModel=unlimited) — render the
                                        // config-sourced "Unlimited" string, not a
                                        // finite GB count.
                                        state.servicePlanPeriodType == ServicePlanPeriodType.monthly
                                            ? S.current.subscriptionsPackageUnlimited
                                            : S.current.subscriptionsPackageUnlimited,
                                        S.current.subscriptionsPremiumDescription,
                                        S.current.subscriptionsFeatureNoLogs,
                                        S.current.subscriptionsPremiumDescription3,
                                        S.current.subscriptionsFeatureUpTo(ConfigPremiumPlan.maxDevices),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
            bottomNavigationBar: SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: ElevatedButton(
                  // Disabled while nothing is selected AND whenever the store
                  // products failed to load (a stale selection must not allow
                  // a purchase attempt with no products).
                  onPressed: state.products.isEmpty || state.product == null ? null : () => buy(state.product!),
                  child: Text(S.current.subscriptionsButtonTitle),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
