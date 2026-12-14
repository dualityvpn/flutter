import 'package:duality/core/extensions/context_extension.dart';
import 'package:duality/core/theme/app_styles_theme.dart';
import 'package:duality/core/ui/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class IconRowItem extends StatelessWidget {
  final String asset;
  final String title;
  final String subtitle;
  final TextStyle? titleTextStyle;
  final TextStyle? subtitleTextStyle;
  final Color? iconColor;
  final Color? titleColor;

  const IconRowItem({
    super.key,
    required this.asset,
    required this.title,
    required this.subtitle,
    this.titleTextStyle,
    this.subtitleTextStyle,
    this.iconColor,
    this.titleColor,
  });

  @override
  Widget build(BuildContext context) {
    final AppStylesTheme? styles = context.styles;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SvgPicture.asset(
          asset,
          colorFilter: ColorFilter.mode(iconColor ?? AppColors.white, BlendMode.srcIn),
        ),
        const SizedBox(width: 10.0),
        Flexible(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 4.0,
            children: [
              Text(
                title,
                style:
                    titleTextStyle ??
                    styles?.titleMedium.copyWith(
                      color: titleColor ?? AppColors.white,
                    ),
              ),
              Flexible(
                child: Text(
                  subtitle,
                  style: subtitleTextStyle ?? styles?.bodySmall.copyWith(color: AppColors.textGray),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
