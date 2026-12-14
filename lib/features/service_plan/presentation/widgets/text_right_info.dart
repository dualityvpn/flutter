import 'package:duality/core/extensions/context_extension.dart';
import 'package:duality/core/theme/app_styles_theme.dart';
import 'package:duality/core/ui/app_colors.dart';
import 'package:flutter/material.dart';

class TextRightInfo extends StatelessWidget {
  final String value;
  final String name;

  const TextRightInfo({
    super.key,
    required this.value,
    required this.name,
  });

  @override
  Widget build(BuildContext context) {
    final AppStylesTheme? styles = context.styles;

    return Text.rich(
      TextSpan(
        text: "$value\n",
        children: [
          TextSpan(
            text: name,
            style: styles?.bodySmall.copyWith(
              color: AppColors.white,
              height: 1,
            ),
          ),
        ],
      ),
      style: styles?.bodyMedium.copyWith(
        color: AppColors.white,
        fontWeight: FontWeight.w600,
      ),
      textAlign: TextAlign.end,
    );
  }
}
