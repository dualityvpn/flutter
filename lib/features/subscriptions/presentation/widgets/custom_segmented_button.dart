import 'package:duality/core/enums/service_plan_period_type.dart';
import 'package:duality/core/extensions/context_extension.dart';
import 'package:duality/core/theme/app_themes.dart';
import 'package:duality/core/ui/app_colors.dart';
import 'package:flutter/material.dart';

class CustomSegmentedButton<T> extends StatelessWidget {
  final ServicePlanPeriodType selectedValue;
  final ValueChanged<T> onChanged;

  const CustomSegmentedButton({
    super.key,
    required this.selectedValue,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final styles = context.styles;

    return Container(
      padding: const EdgeInsets.all(5.0),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppThemes.borderRadiusValue),
        color: AppColors.lightGray,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.max,
        // spacing: 4.0,
        children: ServicePlanPeriodType.values
            .map(
              (type) => Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onTap: () => onChanged(type as T),
                  child: Container(
                    height: 40,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14.0),
                      color: type == selectedValue ? AppColors.white : Colors.transparent,
                    ),
                    child: Text(
                      type.text(context),
                      style: styles?.bodySmall.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ),
            )
            .toList(),
      ),
    );
  }
}
