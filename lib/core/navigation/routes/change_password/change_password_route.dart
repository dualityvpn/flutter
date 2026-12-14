part of 'package:duality/core/navigation/app_router.dart';

RouteBase get changePasswordRoute => GoRoute(
  path: AppRoutes.changePassword.path,
  name: AppRoutes.changePassword.name,
  builder: (context, state) => const ChangePasswordInjector(),
);
