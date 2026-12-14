part of 'package:duality/core/navigation/app_router.dart';

RouteBase get initRoute => GoRoute(
  path: AppRoutes.init.path,
  name: AppRoutes.init.name,
  builder: (context, state) => const InitPage(),
);
