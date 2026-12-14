part of 'package:duality/core/navigation/app_router.dart';

RouteBase get routingEmptyRoute => GoRoute(
  path: AppRoutes.routingEmpty.path,
  name: AppRoutes.routingEmpty.name,
  builder: (context, state) => const EmptyRoutingPage(),
);
