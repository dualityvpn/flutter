part of 'package:duality/core/navigation/app_router.dart';

RouteBase get acceptVpnPrivacyPolicyRoute => GoRoute(
  path: AppRoutes.acceptVpnPrivacyPolicy.path,
  name: AppRoutes.acceptVpnPrivacyPolicy.name,
  builder: (context, state) => const AcceptVpnPrivacyPolicyInjector(),
);
