import 'package:duality/core/ui/app_colors.dart';
import 'package:flutter/material.dart';

abstract class AppTextStyles {
  static const TextStyle displayLarge = TextStyle(
    inherit: false,
    fontSize: 46.0,
    height: 1.43,
    fontFamily: 'OpenSans',
    fontWeight: FontWeight.w600,
    color: AppColors.white,
  );

  static const TextStyle titleLargeS = TextStyle(
    fontSize: 21.0,
    height: 1.19,
    fontFamily: 'OpenSans',
    fontWeight: FontWeight.w600,
    color: AppColors.textBlack,
  );

  static const TextStyle titleLarge = TextStyle(
    fontSize: 17.0,
    height: 1.29,
    fontFamily: 'OpenSans',
    fontWeight: FontWeight.w600,
    color: AppColors.textBlack,
  );

  static const TextStyle titleMedium = TextStyle(
    fontSize: 16.0,
    height: 1.25,
    fontFamily: 'OpenSans',
    fontWeight: FontWeight.w600,
  );

  static const TextStyle bodyMedium = TextStyle(
    fontSize: 14.0,
    height: 1.14,
    fontFamily: 'OpenSans',
    fontWeight: FontWeight.w400,
  );

  static const TextStyle bodySmall = TextStyle(
    fontSize: 12.0,
    height: 1.33,
    fontFamily: 'OpenSans',
    fontWeight: FontWeight.w400,
  );

  static const TextStyle input = TextStyle(
    fontSize: 16.0,
    height: 1.25,
    fontFamily: 'OpenSans',
    fontWeight: FontWeight.normal,
    color: AppColors.white,
  );

  static const TextStyle snackBar = TextStyle(
    fontSize: 18.0,
    height: 1.29,
    fontFamily: 'OpenSans',
    fontWeight: FontWeight.w600,
    color: AppColors.white,
  );
}
