part of 'package:duality/core/navigation/app_router.dart';

RouteBase get servicePlanRoute => GoRoute(
  path: AppRoutes.main.path,
  name: AppRoutes.main.name,
  builder: (context, state) => const ServicePlanInjector(),
  routes: [
    profileRoute,
    settingsRoute,
    referralRoute,
    routerSetupRoute,
    routingMainRoute,
    subscriptionsRoute,
    serversRoute,
    acceptVpnPrivacyPolicyRoute,
  ],
);
