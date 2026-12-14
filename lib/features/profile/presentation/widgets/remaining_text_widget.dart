import 'package:duality/core/extensions/context_extension.dart';
import 'package:duality/core/extensions/num_extension.dart';
import 'package:duality/core/theme/app_styles_theme.dart';
import 'package:duality/core/ui/app_colors.dart';
import 'package:flutter/material.dart';

class RemainingTextWidget extends StatelessWidget {
  final num remains;
  final num maxUsage;
  final String units;
  final TextStyle? textStyle;
  final TextSpan? child;

  const RemainingTextWidget({
    super.key,
    required this.remains,
    required this.maxUsage,
    required this.units,
    this.textStyle,
    this.child,
  });

  @override
  Widget build(BuildContext context) {
    final AppStylesTheme? styles = context.styles;
    // iOS uses 80% threshold (20% remaining) - turn red when less than 20% remains
    final Color textColor = remains > maxUsage * 0.2 ? AppColors.blue : AppColors.red;

    return Text.rich(
      TextSpan(
        children: [
          ?child,
          TextSpan(
            text: remains.format(),
            style: TextStyle(color: textColor),
          ),
          const TextSpan(text: '/'),
          TextSpan(
            text: maxUsage.format(),
          ),
          TextSpan(text: " $units"),
        ],
      ),
      style: textStyle ?? styles?.titleMedium.copyWith(color: AppColors.black),
    );
  }
}
