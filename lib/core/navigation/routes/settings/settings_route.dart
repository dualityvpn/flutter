part of 'package:duality/core/navigation/app_router.dart';

RouteBase get settingsRoute => GoRoute(
  path: AppRoutes.settings.path,
  name: AppRoutes.settings.name,
  builder: (context, state) => const SettingsInjector(),
  routes: [
    languageRoute,
    notificationsRoute,
    enterCodeRoute,
    networkRoute,
  ],
);
