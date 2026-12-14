part of 'package:duality/core/navigation/app_router.dart';

RouteBase get loginByEmailRoute => GoRoute(
  path: AppRoutes.loginByEmail.path,
  name: AppRoutes.loginByEmail.name,
  builder: (context, state) => const WelcomeBackInjector(),
);
