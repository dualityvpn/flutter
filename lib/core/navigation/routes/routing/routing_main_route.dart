part of 'package:duality/core/navigation/app_router.dart';

RouteBase get routingMainRoute => ShellRoute(
  builder: (context, state, child) => RoutingInjector(child: child),
  routes: [
    routingEmptyRoute,
    routingFirstRoute,
    rulesRoute,
    createRuleRoute,
  ],
);
