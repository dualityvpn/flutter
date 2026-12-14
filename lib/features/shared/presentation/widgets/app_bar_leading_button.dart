import 'package:duality/core/extensions/context_extension.dart';
import 'package:duality/core/ui/assets_catalog.dart';
import 'package:duality/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:go_router/go_router.dart';

class AppBarLeadingButton extends StatelessWidget {
  final Color? color;

  const AppBarLeadingButton({
    super.key,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    // final AppStylesTheme? styles = context.styles;

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: () => context.pop(),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 9.0),
        child: Row(
          children: [
            const SizedBox(
              width: 18.0,
            ),
            SvgPicture.asset(
              AssetsCatalog.arrowLeft,
              matchTextDirection: true,
              colorFilter: color == null ? null : ColorFilter.mode(color!, BlendMode.srcIn),
            ),
            Text(
              S.of(context).navigationBack,
              style: context.styles?.bodyMedium.copyWith(color: color),
            ),
          ],
        ),
      ),
    );
  }
}
