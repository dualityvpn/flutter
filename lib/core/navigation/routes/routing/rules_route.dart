part of 'package:duality/core/navigation/app_router.dart';

RouteBase get rulesRoute => GoRoute(
  path: AppRoutes.rules.path,
  name: AppRoutes.rules.name,
  builder: (context, state) => const RulesInjector(),
);
