import 'package:duality/core/theme/app_colors_theme.dart';
import 'package:duality/core/theme/app_styles_theme.dart';
import 'package:flutter/material.dart';

extension ContextExtension on BuildContext {
  AppStylesTheme? get styles => Theme.of(this).extension<AppStylesTheme>();

  AppColorsTheme? get colors => Theme.of(this).extension<AppColorsTheme>();
}
