import 'package:duality/core/extensions/context_extension.dart';
import 'package:duality/core/theme/app_styles_theme.dart';
import 'package:flutter/material.dart';

class SettingsTitle extends StatelessWidget {
  final String title;

  const SettingsTitle({
    super.key,
    required this.title,
  });

  @override
  Widget build(BuildContext context) {
    final AppStylesTheme? styles = context.styles;

    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Text(
        title,
        style: styles?.titleLarge.copyWith(
          fontSize: 21.0,
          height: 1.19,
        ),
      ),
    );
  }
}
