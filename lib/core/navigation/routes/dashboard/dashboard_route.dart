part of 'package:duality/core/navigation/app_router.dart';

RouteBase get dashboardRoute => GoRoute(
  path: AppRoutes.dashboard.path,
  name: AppRoutes.dashboard.name,
  builder: (context, state) => const DashboardPage(),
);
