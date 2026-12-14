part of 'package:duality/core/navigation/app_router.dart';

RouteBase get authRoute => ShellRoute(
  builder: (context, state, child) => child,
  routes: [
    welcomeRoute,
    loginByEmailRoute,
    registrationByEmailRoute,
    resetPasswordRoute,
  ],
);
