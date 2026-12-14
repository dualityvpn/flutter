part of 'package:duality/core/navigation/app_router.dart';

RouteBase get resetPasswordRoute => GoRoute(
  path: AppRoutes.resetPassword.path,
  name: AppRoutes.resetPassword.name,
  builder: (context, state) => const ResetPasswordInjector(),
);
