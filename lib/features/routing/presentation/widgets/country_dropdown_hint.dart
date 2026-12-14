import 'package:duality/core/extensions/context_extension.dart';
import 'package:duality/core/theme/app_styles_theme.dart';
import 'package:duality/core/ui/app_colors.dart';
import 'package:duality/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';

class CountryDropdownHint extends StatelessWidget {
  final String? imageAsset;
  final String? hintText;

  const CountryDropdownHint({
    super.key,
    this.imageAsset,
    this.hintText,
  });

  @override
  Widget build(BuildContext context) {
    final AppStylesTheme? styles = context.styles;

    return Row(
      spacing: 16.0,
      children: [
        if (imageAsset != null)
          SvgPicture.asset(
            imageAsset!,
            width: 24.0,
            height: 24.0,
            colorFilter: const ColorFilter.mode(
              AppColors.gray,
              BlendMode.srcIn,
            ),
          ),
        Text(
          hintText ?? S.current.customRoutingSelectedCountry,
          style: styles?.titleMedium.copyWith(
            color: AppColors.gray,
            fontWeight: FontWeight.normal,
          ),
        ),
      ],
    );
  }
}
