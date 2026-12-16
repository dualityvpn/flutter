import 'package:duality/core/di/injectable.dart';
import 'package:duality/core/services/subscription/subscription_navigation_service.dart';
import 'package:duality/core/ui/app_colors.dart';
import 'package:duality/features/shared/presentation/widgets/text_badge.dart';
import 'package:duality/generated/l10n.dart';
import 'package:flutter/material.dart';

class UpgradeNowButton extends StatelessWidget {
  const UpgradeNowButton({super.key});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => getIt<SubscriptionNavigationService>().navigateToSubscription(context),
      behavior: HitTestBehavior.translucent,
      child: Padding(
        padding: const EdgeInsetsGeometry.symmetric(vertical: 16.0),
        child: TextBadge(
          title: S.current.dashboardLimitExhaustedButtonTitle,
          backgroundColor: AppColors.black,
        ),
      ),
    );
  }
}
