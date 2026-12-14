part of 'package:duality/core/navigation/app_router.dart';

RouteBase get profileRoute => GoRoute(
  path: AppRoutes.profile.path,
  name: AppRoutes.profile.name,
  builder: (context, state) => const ProfileInjector(),
  routes: [
    changePasswordRoute,
    changeEmailRoute,
  ],
);
