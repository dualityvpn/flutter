part of 'package:duality/core/navigation/app_router.dart';

RouteBase get networkRoute => GoRoute(
  path: AppRoutes.network.path,
  name: AppRoutes.network.name,
  builder: (context, state) => const NetworkInjector(),
);
