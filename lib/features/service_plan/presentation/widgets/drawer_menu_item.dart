import 'package:duality/core/extensions/context_extension.dart';
import 'package:duality/core/theme/app_styles_theme.dart';
import 'package:duality/core/ui/app_colors.dart';
import 'package:duality/core/ui/assets_catalog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';

class DrawerMenuItem extends StatelessWidget {
  final String asset;
  final String title;
  final VoidCallback onPressed;
  final Widget? badge;

  const DrawerMenuItem({
    super.key,
    required this.asset,
    required this.title,
    required this.onPressed,
    this.badge,
  });

  @override
  Widget build(BuildContext context) {
    final AppStylesTheme? styles = context.styles;

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: onPressed,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 12.0),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Row(
                children: [
                  SvgPicture.asset(asset),
                  const SizedBox(width: 12.0),
                  Flexible(
                    child: Text(
                      title,
                      style: styles?.titleMedium.copyWith(
                        color: AppColors.white,
                        fontWeight: FontWeight.w400,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
            if (badge != null)
              Padding(
                padding: const EdgeInsetsDirectional.only(start: 8.0, end: 8.0),
                child: badge,
              ),
            SvgPicture.asset(AssetsCatalog.arrowRight, matchTextDirection: true),
          ],
        ),
      ),
    );
  }
}
