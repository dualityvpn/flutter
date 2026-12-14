import 'package:duality/core/extensions/context_extension.dart';
import 'package:duality/core/theme/app_styles_theme.dart';
import 'package:duality/core/ui/app_colors.dart';
import 'package:duality/core/ui/assets_catalog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class CustomFormLabel extends StatelessWidget {
  final String title;
  final String? subtitle;
  const CustomFormLabel({
    super.key,
    required this.title,
    this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final AppStylesTheme? styles = context.styles;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                title,
                style: styles?.titleMedium.copyWith(color: AppColors.textBlack),
              ),
              if (subtitle != null)
                Text(
                  subtitle!,
                  style: styles?.bodySmall.copyWith(color: AppColors.gray),
                ),
            ],
          ),
        ),
        SvgPicture.asset(AssetsCatalog.info),
      ],
    );
  }
}
