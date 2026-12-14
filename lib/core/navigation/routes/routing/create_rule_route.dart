part of 'package:duality/core/navigation/app_router.dart';

RouteBase get createRuleRoute => GoRoute(
  path: AppRoutes.createRule.path,
  name: AppRoutes.createRule.name,
  builder: (context, state) => CreateRuleInjector(rule: state.extra as RuleEntity?),
);
