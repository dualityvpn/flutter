import 'package:duality/core/extensions/context_extension.dart';
import 'package:duality/core/theme/app_styles_theme.dart';
import 'package:duality/core/theme/app_themes.dart';
import 'package:duality/core/ui/app_colors.dart';
import 'package:duality/features/shared/presentation/widgets/text_badge.dart';
import 'package:duality/generated/l10n.dart';
import 'package:duality/generated/product_config.dart';
import 'package:flutter/material.dart';

class RecommendAppCard extends StatelessWidget {
  const RecommendAppCard({super.key});

  @override
  Widget build(BuildContext context) {
    final AppStylesTheme? styles = context.styles;

    return Container(
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        color: AppColors.gray,
        borderRadius: BorderRadius.circular(AppThemes.borderRadiusValue),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            spacing: 8.0,
            children: [
              Flexible(
                child: Text(
                  S.current.referralFreeTitle,
                  style: styles?.titleMedium.copyWith(color: AppColors.white),
                ),
              ),
              // Referral bonus: string and amount from duality-config
              // (Referral.Free.GB, plans.json referral.rewardGb).
              TextBadge(title: S.current.referralFreeGB(ConfigReferral.rewardGb)),
            ],
          ),
          const SizedBox(height: 15.0),
          Text(
            S.current.referralSubtitle,
            style: styles?.bodyMedium.copyWith(color: AppColors.white),
          ),
        ],
      ),
    );
  }
}
