import 'package:duality/core/di/injectable.dart';
import 'package:duality/core/extensions/context_extension.dart';
import 'package:duality/core/services/subscription/subscription_navigation_service.dart';
import 'package:duality/core/theme/app_styles_theme.dart';
import 'package:duality/core/ui/app_colors.dart';
import 'package:duality/generated/l10n.dart';
import 'package:flutter/material.dart';

class UpgradeNowButton extends StatelessWidget {
  const UpgradeNowButton({super.key});

  @override
  Widget build(BuildContext context) {
    final AppStylesTheme? styles = context.styles;

    return GestureDetector(
      onTap: () => getIt<SubscriptionNavigationService>().navigateToSubscription(context),
      behavior: HitTestBehavior.translucent,
      child: Padding(
        padding: const EdgeInsetsGeometry.symmetric(vertical: 16.0),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20.0),
            color: AppColors.black,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 4.0),
            child: Text(
              S.current.dashboardLimitExhaustedButtonTitle,
              style: styles?.bodySmall.copyWith(
                color: AppColors.white,
                height: 1.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
