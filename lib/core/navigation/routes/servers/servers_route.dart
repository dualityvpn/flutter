part of 'package:duality/core/navigation/app_router.dart';

RouteBase get serversRoute => GoRoute(
  path: AppRoutes.servers.path,
  name: AppRoutes.servers.name,
  builder: (context, state) => const ServersInjector(),
);
