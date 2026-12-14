import 'package:duality/core/extensions/context_extension.dart';
import 'package:duality/core/theme/app_styles_theme.dart';
import 'package:duality/core/ui/app_colors.dart';
import 'package:duality/core/ui/assets_catalog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';

class SettingsItem extends StatelessWidget {
  final String title;
  final String? subtitle;
  final String asset;
  final VoidCallback onPressed;
  final Widget? badge;

  const SettingsItem({
    super.key,
    required this.title,
    this.subtitle,
    required this.asset,
    required this.onPressed,
    this.badge,
  });

  @override
  Widget build(BuildContext context) {
    final AppStylesTheme? styles = context.styles;

    return GestureDetector(
      onTap: onPressed,
      behavior: HitTestBehavior.translucent,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Row(
                children: [
                  SvgPicture.asset(
                    asset,
                    colorFilter: const ColorFilter.mode(AppColors.textBlack, BlendMode.srcIn),
                  ),
                  const SizedBox(width: 12.0),
                  Flexible(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: styles?.titleMedium.copyWith(
                            fontWeight: FontWeight.w400,
                            color: AppColors.textBlack,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (subtitle != null) ...[
                          const SizedBox(height: 4.0),
                          Text(
                            subtitle!,
                            style: styles?.bodyMedium.copyWith(
                              color: AppColors.gray,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                if (badge != null)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8.0),
                    child: badge,
                  ),
                SvgPicture.asset(
                  AssetsCatalog.arrowRight,
                  matchTextDirection: true,
                  colorFilter: const ColorFilter.mode(AppColors.gray, BlendMode.srcIn),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
