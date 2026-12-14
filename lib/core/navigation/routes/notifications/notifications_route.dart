part of 'package:duality/core/navigation/app_router.dart';

RouteBase get notificationsRoute => GoRoute(
  path: AppRoutes.notifications.path,
  name: AppRoutes.notifications.name,
  builder: (context, state) => const NotificationsInjector(),
);
