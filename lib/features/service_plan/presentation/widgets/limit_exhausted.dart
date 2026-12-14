import 'package:duality/core/extensions/context_extension.dart';
import 'package:duality/core/theme/app_styles_theme.dart';
import 'package:duality/core/ui/app_colors.dart';
import 'package:duality/features/service_plan/presentation/widgets/upgrade_now_button.dart';
import 'package:duality/generated/l10n.dart';
import 'package:flutter/material.dart';

class LimitExhausted extends StatelessWidget {
  const LimitExhausted({super.key});

  @override
  Widget build(BuildContext context) {
    final AppStylesTheme? styles = context.styles;

    return Container(
      padding: const EdgeInsets.only(left: 16.0, top: 16.0, right: 16.0),
      decoration: BoxDecoration(
        color: AppColors.inactiveGray,
        borderRadius: BorderRadius.circular(20.0),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            S.current.dashboardLimitExhaustedTitle,
            style: styles?.titleMedium.copyWith(color: AppColors.black),
          ),
          const SizedBox(height: 4.0),
          Text(
            S.current.dashboardLimitExhaustedDescription,
            style: styles?.bodySmall.copyWith(
              color: AppColors.black,
              height: 1.17,
            ),
          ),
          const Align(
            alignment: AlignmentDirectional.centerEnd,
            child: UpgradeNowButton(),
          ),
        ],
      ),
    );
  }
}
