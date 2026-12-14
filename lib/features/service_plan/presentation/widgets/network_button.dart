import 'package:duality/core/extensions/context_extension.dart';
import 'package:duality/core/navigation/app_routes.dart';
import 'package:duality/core/theme/app_styles_theme.dart';
import 'package:duality/core/ui/app_colors.dart';
import 'package:duality/core/ui/assets_catalog.dart';
import 'package:duality/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

class NetworkButton extends StatelessWidget {
  const NetworkButton({super.key});

  @override
  Widget build(BuildContext context) {
    final AppStylesTheme? styles = context.styles;

    return GestureDetector(
      onTap: () => context.pushNamed(AppRoutes.network.name),
      behavior: HitTestBehavior.translucent,
      child: Padding(
        padding: const EdgeInsetsGeometry.symmetric(vertical: 12.0),
        child: Row(
          children: [
            SvgPicture.asset(AssetsCatalog.shield),
            const SizedBox(width: 8.0),
            Text(
              S.current.networkTitle,
              style: styles?.titleMedium.copyWith(color: AppColors.white),
            ),
            const Spacer(),
            SvgPicture.asset(AssetsCatalog.circleRightArrow, matchTextDirection: true),
          ],
        ),
      ),
    );
  }
}
