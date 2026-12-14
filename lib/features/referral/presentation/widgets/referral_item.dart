import 'dart:ui';

import 'package:duality/core/extensions/context_extension.dart';
import 'package:duality/core/theme/app_styles_theme.dart';
import 'package:duality/core/ui/app_colors.dart';
import 'package:duality/generated/l10n.dart';
import 'package:duality/generated/product_config.dart';
import 'package:flutter/material.dart';

class ReferralItem extends StatelessWidget {
  final String email;
  final bool value;

  const ReferralItem({
    super.key,
    required this.email,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final AppStylesTheme? styles = context.styles;

    return ClipRRect(
      borderRadius: BorderRadiusGeometry.circular(16.0),
      child: BackdropFilter(
        filter: ImageFilter.blur(
          sigmaX: 14,
          sigmaY: 14,
        ),
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 16.0, vertical: value ? 16.0 : 8.5),
          decoration: BoxDecoration(
            color: AppColors.elevatedButtonColor,
            borderRadius: BorderRadius.circular(16.0),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  email,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: styles?.titleMedium.copyWith(
                    fontWeight: FontWeight.w400,
                    color: AppColors.gray,
                  ),
                ),
              ),
              if (value)
                // Referral reward per invited friend, from duality-config
                // (plans.json referral.rewardGb).
                Text(
                  '${ConfigReferral.rewardGb} ${S.current.commonGB}',
                  style: styles?.titleMedium.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.gray,
                  ),
                )
              else
                Text.rich(
                  TextSpan(
                    text: '${S.current.commonPremium}\n',
                    children: [
                      const TextSpan(
                        text: '1 month',
                        style: TextStyle(
                          color: AppColors.black,
                          fontSize: 10,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ],
                    style: styles?.titleMedium.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.gray,
                    ),
                  ),
                  textAlign: TextAlign.end,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
