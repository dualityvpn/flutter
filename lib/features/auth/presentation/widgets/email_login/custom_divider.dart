import 'package:duality/core/extensions/context_extension.dart';
import 'package:duality/core/theme/app_styles_theme.dart';
import 'package:duality/generated/l10n.dart';
import 'package:flutter/material.dart';

class CustomDivider extends StatelessWidget {
  const CustomDivider({super.key});

  @override
  Widget build(BuildContext context) {
    final AppStylesTheme? styles = context.styles;

    return Row(
      children: [
        const Expanded(
          child: Divider(),
        ),
        const SizedBox(width: 20.0),
        Text(
          S.current.sigInOr,
          style: styles?.titleMedium,
        ),
        const SizedBox(width: 20.0),
        const Expanded(
          child: Divider(),
        ),
      ],
    );
  }
}
