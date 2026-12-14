import 'dart:ui';

import 'package:duality/core/extensions/context_extension.dart';
import 'package:duality/core/theme/app_styles_theme.dart';
import 'package:duality/core/theme/app_themes.dart';
import 'package:duality/core/ui/app_colors.dart';
import 'package:flutter/material.dart';

class CustomButton extends StatelessWidget {
  final VoidCallback onPressed;
  final Widget? icon;
  final String? label;
  final Widget? child;
  final EdgeInsetsGeometry padding;

  const CustomButton({
    super.key,
    required this.onPressed,
    this.icon,
    this.label,
    this.child,
    this.padding = const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
  });

  @override
  Widget build(BuildContext context) {
    final AppStylesTheme? styles = context.styles;

    return GestureDetector(
      onTap: onPressed,
      behavior: HitTestBehavior.translucent,
      child: ClipRRect(
        borderRadius: BorderRadiusGeometry.circular(AppThemes.borderRadiusValue),
        child: BackdropFilter(
          filter: ImageFilter.blur(
            sigmaX: 14,
            sigmaY: 14,
          ),
          child: Container(
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.elevatedButtonColor,
              borderRadius: BorderRadius.circular(AppThemes.borderRadiusValue),
            ),
            padding: padding,
            child:
                child ??
                ((icon == null || label == null)
                    ? const SizedBox.shrink()
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          icon!,
                          const SizedBox(width: 10.0),
                          Text(
                            label!,
                            style: styles?.titleMedium.copyWith(height: 1.125),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      )),
          ),
        ),
      ),
    );
  }
}
