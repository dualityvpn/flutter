import 'package:duality/core/ui/app_colors.dart';
import 'package:flutter/material.dart';

abstract class AppGradients {
  static const welcomeGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      AppColors.gradientGray,
      AppColors.black,
    ],
    stops: [0.1991, 1],
  );
}
