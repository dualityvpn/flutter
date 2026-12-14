part of 'package:duality/core/navigation/app_router.dart';

RouteBase get languageRoute => GoRoute(
  path: AppRoutes.language.path,
  name: AppRoutes.language.name,
  builder: (context, state) => const LanguageInjector(),
);
