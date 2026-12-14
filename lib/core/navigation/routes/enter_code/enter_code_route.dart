part of 'package:duality/core/navigation/app_router.dart';

RouteBase get enterCodeRoute => GoRoute(
  path: AppRoutes.enterCode.path,
  name: AppRoutes.enterCode.name,
  builder: (context, state) => const EnterCodeInjector(),
);
