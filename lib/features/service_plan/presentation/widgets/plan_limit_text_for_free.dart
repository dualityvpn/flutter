import 'package:duality/core/extensions/context_extension.dart';
import 'package:duality/core/theme/app_styles_theme.dart';
import 'package:duality/core/ui/app_colors.dart';
import 'package:duality/features/profile/presentation/widgets/remaining_text_widget.dart';
import 'package:duality/generated/l10n.dart';
import 'package:flutter/material.dart';

class PlanLimitTextForFree extends StatelessWidget {
  final double currentUsage;
  final double maxUsage;
  final String unitsOfMeasurement;
  final String? nextReset;

  const PlanLimitTextForFree({
    super.key,
    required this.currentUsage,
    required this.maxUsage,
    required this.unitsOfMeasurement,
    required this.nextReset,
  });

  @override
  Widget build(BuildContext context) {
    final AppStylesTheme? styles = context.styles;
    final double remains = maxUsage - currentUsage;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        RemainingTextWidget(
          remains: remains,
          maxUsage: maxUsage,
          units: unitsOfMeasurement,
          textStyle: styles?.bodySmall.copyWith(
            fontWeight: FontWeight.w600,
            height: 1,
            color: AppColors.white,
          ),
          child: TextSpan(text: "${S.current.dashboardTrafficAvailable} "),
        ),
        if (nextReset?.isNotEmpty ?? false)
          Text(
            nextReset!,
            style: styles?.bodySmall.copyWith(
              height: 1,
              color: AppColors.white,
            ),
          ),
      ],
    );
  }
}
