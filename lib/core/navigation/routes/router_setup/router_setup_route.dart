part of 'package:duality/core/navigation/app_router.dart';

RouteBase get routerSetupRoute => GoRoute(
  path: AppRoutes.routerSetup.path,
  name: AppRoutes.routerSetup.name,
  builder: (context, state) => RouterSetupPage(guideUrl: RouterSetupGuide.url),
);
