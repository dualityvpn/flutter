import 'package:duality/core/extensions/context_extension.dart';
import 'package:duality/core/theme/app_styles_theme.dart';
import 'package:duality/core/ui/app_colors.dart';
import 'package:flutter/material.dart';

class SubscriptionCardItem extends StatelessWidget {
  final Widget child;
  final String title;

  const SubscriptionCardItem({
    super.key,
    required this.child,
    required this.title,
  });

  @override
  Widget build(BuildContext context) {
    final AppStylesTheme? styles = context.styles;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        child,
        Text(
          title,
          style: styles?.bodyMedium.copyWith(
            color: AppColors.gray,
          ),
        ),
      ],
    );
  }
}
