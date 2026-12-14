part of 'package:duality/core/navigation/app_router.dart';

RouteBase get welcomeRoute => GoRoute(
  path: AppRoutes.welcome.path,
  name: AppRoutes.welcome.name,
  builder: (context, state) => const WelcomeInjector(),
);
