part of 'package:duality/core/navigation/app_router.dart';

RouteBase get changeEmailRoute => GoRoute(
  path: AppRoutes.changeEmail.path,
  name: AppRoutes.changeEmail.name,
  builder: (context, state) => const ChangeEmailInjector(),
);
