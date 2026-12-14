part of 'package:duality/core/navigation/app_router.dart';

RouteBase get referralRoute => GoRoute(
  path: AppRoutes.referral.path,
  name: AppRoutes.referral.name,
  builder: (context, state) => const ReferralPage(),
);
