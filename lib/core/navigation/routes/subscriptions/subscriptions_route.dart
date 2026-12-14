part of 'package:duality/core/navigation/app_router.dart';

RouteBase get subscriptionsRoute => GoRoute(
  path: AppRoutes.subscription.path,
  name: AppRoutes.subscription.name,
  builder: (context, state) => const SubscriptionsInjector(),
);
