import 'package:duality/core/extensions/context_extension.dart';
import 'package:duality/core/theme/app_styles_theme.dart';
import 'package:duality/core/ui/app_colors.dart';
import 'package:duality/core/ui/assets_catalog.dart';
import 'package:duality/features/shared/presentation/widgets/custom_radio_button.dart';
import 'package:duality/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';

class ExcludeAllWidget extends StatelessWidget {
  final VoidCallback? onPressed;
  final bool isSelected;

  const ExcludeAllWidget({
    super.key,
    required this.onPressed,
    required this.isSelected,
  });

  @override
  Widget build(BuildContext context) {
    final AppStylesTheme? styles = context.styles;

    return GestureDetector(
      onTap: onPressed,
      behavior: HitTestBehavior.translucent,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Row(
                children: [
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 12.0),
                    child: SvgPicture.asset(
                      AssetsCatalog.exclude,
                      alignment: Alignment.center,
                      colorFilter: const ColorFilter.mode(AppColors.gray, BlendMode.srcIn),
                    ),
                  ),
                  Flexible(
                    child: Text(
                      S.current.customRoutingMainServerExcludeAllTitle,
                      style: styles?.titleMedium.copyWith(
                        fontWeight: FontWeight.w400,
                        color: AppColors.black,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
            CustomRadioButton(isSelected: isSelected),
          ],
        ),
      ),
    );
  }
}
