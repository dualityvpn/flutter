import 'package:duality/core/theme/app_colors_theme.dart';
import 'package:duality/core/theme/app_styles_theme.dart';
import 'package:duality/core/ui/app_colors.dart';
import 'package:duality/core/ui/app_text_styles.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

final class AppThemes {
  static const double borderRadiusValue = 20.0;

  static ThemeData light =
      ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
        textTheme: Typography().white,
        primaryTextTheme: Typography().white,
        textSelectionTheme: const TextSelectionThemeData(cursorColor: AppColors.white),
        dividerColor: AppColors.gray,
        snackBarTheme: const SnackBarThemeData(backgroundColor: AppColors.black),
        appBarTheme: AppBarTheme(
          systemOverlayStyle: SystemUiOverlayStyle.light,
          titleTextStyle: AppTextStyles.titleLarge.copyWith(color: AppColors.white),
          centerTitle: true,
          backgroundColor: Colors.transparent,
          elevation: 0,
          iconTheme: const IconThemeData(color: AppColors.white),
          scrolledUnderElevation: 0.0,
          surfaceTintColor: Colors.transparent,
        ),
        drawerTheme: const DrawerThemeData(
          backgroundColor: AppColors.elevatedButtonColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.zero,
          ),
        ),
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(
            foregroundColor: AppColors.gray,
            textStyle: AppTextStyles.titleMedium,
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.white,
            foregroundColor: AppColors.black,
            disabledBackgroundColor: AppColors.gray,
            disabledForegroundColor: AppColors.black,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(borderRadiusValue)),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            elevation: 0.0,
            textStyle: AppTextStyles.titleMedium,
            minimumSize: const Size.fromHeight(50),
          ),
        ),
        bottomSheetTheme: const BottomSheetThemeData(backgroundColor: Colors.transparent),
        inputDecorationTheme: InputDecorationTheme(
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 15.0),
          errorStyle: AppTextStyles.bodySmall.copyWith(color: AppColors.red),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(borderRadiusValue),
            borderSide: const BorderSide(
              width: 1,
              color: AppColors.white,
            ),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(borderRadiusValue),
            borderSide: const BorderSide(
              width: 1,
              color: AppColors.white,
            ),
          ),
          disabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(borderRadiusValue),
            borderSide: const BorderSide(
              width: 1,
              color: AppColors.white,
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(borderRadiusValue),
            borderSide: const BorderSide(
              width: 1,
              color: AppColors.white,
            ),
          ),
          focusedErrorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(borderRadiusValue),
            borderSide: const BorderSide(
              width: 1,
              color: AppColors.red,
            ),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(borderRadiusValue),
            borderSide: const BorderSide(
              width: 1,
              color: AppColors.red,
            ),
          ),
        ),
        checkboxTheme: const CheckboxThemeData(
          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          fillColor: WidgetStatePropertyAll(AppColors.white),
          checkColor: WidgetStatePropertyAll(AppColors.black),
          side: BorderSide.none,
        ),
      ).copyWith(
        extensions: <ThemeExtension>[
          const AppColorsTheme(
            surface: AppColors.surface,
            onSurfaceDark: AppColors.white,
            loadingOverlay: Colors.transparent,
            loadingIndicator: AppColors.white,
          ),
          const AppStylesTheme(
            displayLarge: AppTextStyles.displayLarge,
            titleLarge: AppTextStyles.titleLarge,
            titleMedium: AppTextStyles.titleMedium,
            bodyMedium: AppTextStyles.bodyMedium,
            bodySmall: AppTextStyles.bodySmall,
            input: AppTextStyles.input,
            snackBar: AppTextStyles.snackBar,
          ),
        ],
      );

  static ThemeData blackAndWhite =
      ThemeData(
        useMaterial3: true,
        textTheme: Typography().black,
        primaryTextTheme: Typography().white,
        textSelectionTheme: const TextSelectionThemeData(cursorColor: AppColors.black),
        scaffoldBackgroundColor: AppColors.white,
        snackBarTheme: const SnackBarThemeData(backgroundColor: AppColors.black),
        appBarTheme: const AppBarTheme(
          titleTextStyle: AppTextStyles.titleLarge,
          centerTitle: true,
          backgroundColor: Colors.transparent,
          elevation: 0,
          systemOverlayStyle: SystemUiOverlayStyle.dark,
        ),
        inputDecorationTheme: InputDecorationTheme(
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 15.0),
          errorStyle: AppTextStyles.bodySmall.copyWith(color: AppColors.red),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(borderRadiusValue),
            borderSide: const BorderSide(
              width: 1,
              color: AppColors.black,
            ),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(borderRadiusValue),
            borderSide: const BorderSide(
              width: 1,
              color: AppColors.black,
            ),
          ),
          disabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(borderRadiusValue),
            borderSide: const BorderSide(
              width: 1,
              color: AppColors.black,
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(borderRadiusValue),
            borderSide: const BorderSide(
              width: 1,
              color: AppColors.black,
            ),
          ),
          focusedErrorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(borderRadiusValue),
            borderSide: const BorderSide(
              width: 1,
              color: AppColors.red,
            ),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(borderRadiusValue),
            borderSide: const BorderSide(
              width: 1,
              color: AppColors.red,
            ),
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.black,
            foregroundColor: AppColors.white,
            disabledBackgroundColor: AppColors.lightGray,
            disabledForegroundColor: AppColors.black,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppThemes.borderRadiusValue)),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            elevation: 0.0,
            textStyle: AppTextStyles.titleMedium,
            minimumSize: const Size.fromHeight(50),
          ),
        ),
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(
            backgroundColor: AppColors.white,
            foregroundColor: AppColors.textBlack,
          ),
        ),
        dialogTheme: DialogThemeData(
          backgroundColor: AppColors.white,
          barrierColor: Colors.black38,
          contentTextStyle: AppTextStyles.titleMedium.copyWith(color: AppColors.black),
        ),
      ).copyWith(
        extensions: <ThemeExtension>[
          const AppColorsTheme(
            surface: AppColors.surface,
            onSurfaceDark: AppColors.white,
            loadingOverlay: Colors.black54,
            loadingIndicator: AppColors.white,
          ),
          AppStylesTheme(
            displayLarge: AppTextStyles.displayLarge,
            titleLarge: AppTextStyles.titleLarge,
            titleMedium: AppTextStyles.titleMedium,
            bodyMedium: AppTextStyles.bodyMedium,
            bodySmall: AppTextStyles.bodySmall,
            input: AppTextStyles.input.copyWith(color: AppColors.black),
            snackBar: AppTextStyles.snackBar,
          ),
        ],
      );
}

ButtonStyle elevatedButtonBlack = ElevatedButton.styleFrom(
  backgroundColor: AppColors.black,
  foregroundColor: AppColors.white,
  disabledBackgroundColor: AppColors.lightGray,
  disabledForegroundColor: AppColors.black,
  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppThemes.borderRadiusValue)),
  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
  elevation: 0.0,
  textStyle: AppTextStyles.titleMedium,
  minimumSize: const Size.fromHeight(50),
);

ButtonStyle whiteBorderedElevatedButton = ElevatedButton.styleFrom(
  backgroundColor: AppColors.white,
  foregroundColor: AppColors.gray,
  shape: RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(14.0),
    side: const BorderSide(color: AppColors.gray),
  ),
  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
  elevation: 0.0,
  textStyle: AppTextStyles.titleMedium,
  minimumSize: const Size.fromHeight(36),
);

ButtonStyle blueElevatedButton = ElevatedButton.styleFrom(
  backgroundColor: AppColors.blue,
  foregroundColor: AppColors.white,
  shape: RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(14.0),
  ),
  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
  elevation: 0.0,
  textStyle: AppTextStyles.titleMedium,
  minimumSize: const Size.fromHeight(36),
);
