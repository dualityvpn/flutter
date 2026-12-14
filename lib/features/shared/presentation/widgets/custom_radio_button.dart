import 'package:duality/core/ui/app_colors.dart';
import 'package:duality/core/ui/assets_catalog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';

class CustomRadioButton extends StatelessWidget {
  final bool isSelected;

  const CustomRadioButton({
    super.key,
    required this.isSelected,
  });

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: isSelected ? AppColors.black : AppColors.lightGray,
        shape: BoxShape.circle,
      ),
      child: SizedBox(
        width: 22.0,
        height: 22.0,
        child: isSelected ? SvgPicture.asset(AssetsCatalog.lockCheck) : null,
      ),
    );
  }
}
