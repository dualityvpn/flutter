import 'package:flutter/material.dart';

class AppStylesTheme extends ThemeExtension<AppStylesTheme> {
  final TextStyle displayLarge;
  final TextStyle titleLarge;
  final TextStyle titleMedium;
  final TextStyle bodyMedium;
  final TextStyle bodySmall;
  final TextStyle input;
  final TextStyle snackBar;

  const AppStylesTheme({
    required this.displayLarge,
    required this.titleLarge,
    required this.titleMedium,
    required this.bodyMedium,
    required this.bodySmall,
    required this.input,
    required this.snackBar,
  });

  @override
  ThemeExtension<AppStylesTheme> copyWith({
    TextStyle? displayLarge,
    TextStyle? titleLarge,
    TextStyle? titleMedium,
    TextStyle? bodyMedium,
    TextStyle? bodySmall,
    TextStyle? input,
    TextStyle? snackBar,
  }) => AppStylesTheme(
    displayLarge: displayLarge ?? this.displayLarge,
    titleLarge: titleLarge ?? this.titleLarge,
    titleMedium: titleMedium ?? this.titleMedium,
    bodyMedium: bodyMedium ?? this.bodyMedium,
    bodySmall: bodySmall ?? this.bodySmall,
    input: input ?? this.input,
    snackBar: snackBar ?? this.snackBar,
  );

  @override
  ThemeExtension<AppStylesTheme> lerp(
    covariant ThemeExtension<AppStylesTheme>? other,
    double t,
  ) {
    if (other == null || other is! AppStylesTheme) {
      return this;
    }

    return AppStylesTheme(
      displayLarge: TextStyle.lerp(displayLarge, other.displayLarge, t)!,
      titleLarge: TextStyle.lerp(titleLarge, other.titleLarge, t)!,
      titleMedium: TextStyle.lerp(titleMedium, other.titleMedium, t)!,
      bodyMedium: TextStyle.lerp(bodyMedium, other.bodyMedium, t)!,
      bodySmall: TextStyle.lerp(bodySmall, other.bodySmall, t)!,
      input: TextStyle.lerp(input, other.input, t)!,
      snackBar: TextStyle.lerp(snackBar, other.snackBar, t)!,
    );
  }
}
