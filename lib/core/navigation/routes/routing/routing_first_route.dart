part of 'package:duality/core/navigation/app_router.dart';

RouteBase get routingFirstRoute => GoRoute(
  path: AppRoutes.routingFirst.path,
  name: AppRoutes.routingFirst.name,
  builder: (context, state) => const FirstRoutingPage(),
);
