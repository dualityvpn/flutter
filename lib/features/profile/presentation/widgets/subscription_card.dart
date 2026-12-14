import 'package:duality/core/di/injectable.dart';
import 'package:duality/core/extensions/context_extension.dart';
import 'package:duality/core/formatters/date_formatter.dart';
import 'package:duality/core/services/subscription/subscription_navigation_service.dart';
import 'package:duality/core/theme/app_styles_theme.dart';
import 'package:duality/core/ui/app_colors.dart';
import 'package:duality/features/profile/domain/entities/subscription_type_entity.dart';
import 'package:duality/features/profile/presentation/widgets/subscription_card_item.dart';
import 'package:duality/features/shared/presentation/widgets/text_badge.dart';
import 'package:duality/generated/l10n.dart';
import 'package:flutter/material.dart';

class SubscriptionCard extends StatelessWidget {
  final String subscriptionPlan;
  final String? subscriptionTitle; // Optional custom title
  final DateTime? activeUntil;
  final bool isPremium;
  final Widget? remaining;
  final DateTime? nextReset;
  final bool isVerified;
  final SubscriptionType? subscriptionType;

  const SubscriptionCard({
    super.key,
    required this.subscriptionPlan,
    this.subscriptionTitle,
    this.activeUntil,
    required this.isPremium,
    this.remaining,
    this.nextReset,
    required this.isVerified,
    this.subscriptionType,
  });

  @override
  Widget build(BuildContext context) {
    final AppStylesTheme? styles = context.styles;
    final TextStyle? titleStyle = styles?.titleMedium.copyWith(color: AppColors.black);

    return Container(
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16.0),
        color: AppColors.inactiveGray,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 20.0,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            spacing: 8.0,
            children: [
              Flexible(
                child: SubscriptionCardItem(
                  title: subscriptionTitle ?? S.of(context).accountSubscriptionDescriptionSubscriptionPlan,
                  child: Text(
                    subscriptionPlan,
                    style: titleStyle,
                  ),
                ),
              ),
              if (subscriptionType?.buttonTitle(context) != null)
                Flexible(
                  child: GestureDetector(
                    behavior: HitTestBehavior.translucent,
                    onTap: () => getIt<SubscriptionNavigationService>().navigateToSubscription(context),
                    child: TextBadge(
                      title: subscriptionType!.buttonTitle(context)!,
                      backgroundColor: AppColors.blue,
                    ),
                  ),
                ),
            ],
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 8.0,
            children: [
              if (!isVerified)
                Flexible(
                  child: SubscriptionCardItem(
                    title: S.of(context).accountSubscriptionDescriptionStatus,
                    child: Text(
                      S.of(context).accountNotVerified,
                      style: titleStyle,
                    ),
                  ),
                ),
              if (activeUntil != null)
                Flexible(
                  child: SubscriptionCardItem(
                    title: S.current.subscriptionsFreeActiveUntil,
                    child: Text(
                      DateFormatter.format(activeUntil!),
                      style: titleStyle,
                    ),
                  ),
                ),
              if (nextReset != null)
                Flexible(
                  child: SubscriptionCardItem(
                    title: S.current.accountSubscriptionDescriptionNextReset,
                    child: Text(
                      DateFormatter.format(nextReset!),
                      style: titleStyle,
                    ),
                  ),
                ),
              if (remaining != null)
                Flexible(
                  child: SubscriptionCardItem(
                    title: S.current.accountSubscriptionDescriptionRemaining,
                    child: remaining!,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
