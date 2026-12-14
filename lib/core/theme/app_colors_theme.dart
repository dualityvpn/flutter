import 'package:flutter/material.dart';

@immutable
class AppColorsTheme extends ThemeExtension<AppColorsTheme> {
  final Color surface;
  final Color onSurfaceDark;
  final Color loadingOverlay;
  final Color loadingIndicator;

  const AppColorsTheme({
    required this.surface,
    required this.onSurfaceDark,
    required this.loadingOverlay,
    required this.loadingIndicator,
  });

  @override
  ThemeExtension<AppColorsTheme> copyWith({
    Color? surface,
    Color? onSurfaceDark,
    Color? loadingOverlay,
    Color? loadingIndicator,
  }) => AppColorsTheme(
    surface: surface ?? this.surface,
    onSurfaceDark: onSurfaceDark ?? this.onSurfaceDark,
    loadingOverlay: loadingOverlay ?? this.loadingOverlay,
    loadingIndicator: loadingIndicator ?? this.loadingIndicator,
  );

  @override
  ThemeExtension<AppColorsTheme> lerp(
    covariant ThemeExtension<AppColorsTheme>? other,
    double t,
  ) {
    if (other is! AppColorsTheme) {
      return this;
    }
    return AppColorsTheme(
      surface: Color.lerp(
        surface,
        other.surface,
        t,
      )!,
      onSurfaceDark: Color.lerp(
        surface,
        other.onSurfaceDark,
        t,
      )!,
      loadingOverlay: Color.lerp(
        loadingOverlay,
        other.loadingOverlay,
        t,
      )!,
      loadingIndicator: Color.lerp(
        loadingIndicator,
        other.loadingIndicator,
        t,
      )!,
    );
  }
}
