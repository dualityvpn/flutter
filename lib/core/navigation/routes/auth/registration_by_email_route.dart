part of 'package:duality/core/navigation/app_router.dart';

RouteBase get registrationByEmailRoute => GoRoute(
  path: AppRoutes.registrationByEmail.path,
  name: AppRoutes.registrationByEmail.name,
  builder: (context, state) => const EmailRegistrationInjector(),
);
