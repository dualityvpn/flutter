part of 'package:duality/core/navigation/app_router.dart';

RouteBase get mainRoute => ShellRoute(
  builder: (context, state, child) => child,
  routes: [
    dashboardRoute,
    servicePlanRoute,
  ],
);
