import 'package:duality/core/extensions/context_extension.dart';
import 'package:duality/core/theme/app_styles_theme.dart';
import 'package:duality/core/theme/app_themes.dart';
import 'package:duality/core/ui/app_colors.dart';
import 'package:duality/core/ui/assets_catalog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:go_router/go_router.dart';

class ErrorAlertDialog extends StatelessWidget {
  final Alignment alignment;
  final String? title;
  final String? text;

  const ErrorAlertDialog({
    super.key,
    this.alignment = Alignment.topCenter,
    this.title,
    this.text,
  });

  @override
  Widget build(BuildContext context) {
    final AppStylesTheme? styles = context.styles;
    final double width = MediaQuery.sizeOf(context).width;

    return AlertDialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16.0),
      alignment: alignment,
      contentPadding: const EdgeInsets.all(16.0),
      content: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () => context.pop(),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppThemes.borderRadiusValue),
            color: AppColors.errorBackground,
          ),
          child: SizedBox(
            width: width,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              spacing: 4.0,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.max,
                  children: [
                    Flexible(
                      child: Text(
                        title ?? '',
                        style: styles?.titleMedium.copyWith(color: AppColors.black),
                        textAlign: TextAlign.start,
                      ),
                    ),
                    GestureDetector(
                      onTap: () => context.pop(),
                      behavior: HitTestBehavior.opaque,
                      child: Padding(
                        padding: const EdgeInsets.all(4.0),
                        child: SvgPicture.asset(
                          AssetsCatalog.close,
                          colorFilter: const ColorFilter.mode(AppColors.black, BlendMode.srcIn),
                        ),
                      ),
                    ),
                  ],
                ),
                if (text?.isNotEmpty ?? false)
                  Text(
                    text!,
                    style: styles?.bodySmall.copyWith(color: AppColors.black),
                    textAlign: TextAlign.start,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
