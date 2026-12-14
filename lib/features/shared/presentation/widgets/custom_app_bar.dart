import 'package:duality/core/ui/app_colors.dart';
import 'package:duality/features/shared/presentation/widgets/app_bar_leading_button.dart';
import 'package:flutter/material.dart';

class CustomAppBar extends StatelessWidget implements PreferredSizeWidget {
  final Widget? title;
  final Color leadingColor;
  final Widget? leading;
  final List<Widget>? actions;
  final bool isSubroute;

  const CustomAppBar({
    super.key,
    this.title,
    this.leadingColor = AppColors.white,
    this.leading,
    this.actions,
    this.isSubroute = false,
  });

  @override
  Size get preferredSize => const Size.fromHeight(42.0);

  @override
  Widget build(BuildContext context) {
    return PreferredSize(
      preferredSize: preferredSize,
      child: AppBar(
        leadingWidth: 69.0,
        leading:
            leading ??
            ((ModalRoute.of(context)?.canPop ?? false) || isSubroute ? AppBarLeadingButton(color: leadingColor) : null),
        title: title,
        actions: actions,
        forceMaterialTransparency: true,
      ),
    );
  }
}
