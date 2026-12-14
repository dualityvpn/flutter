import 'package:duality/core/ui/app_colors.dart';
import 'package:duality/core/ui/assets_catalog.dart';
import 'package:duality/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class AddAnotherButton extends StatelessWidget {
  final VoidCallback? onPressed;

  const AddAnotherButton({
    super.key,
    this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 40,
      child: TextButton(
        style: const ButtonStyle(
          padding: WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 0)),
        ),
        onPressed: onPressed,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(S.current.customRoutingAddAnotherButtonTitle),
            const SizedBox(width: 8.0),
            SvgPicture.asset(
              AssetsCatalog.plus,
              colorFilter: onPressed != null ? null : const ColorFilter.mode(AppColors.gray, BlendMode.srcIn),
            ),
          ],
        ),
      ),
    );
  }
}
