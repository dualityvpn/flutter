import 'package:duality/core/navigation/app_routes.dart';
import 'package:duality/core/theme/app_themes.dart';
import 'package:duality/core/ui/app_colors.dart';
import 'package:duality/core/ui/custom_icon.dart';
import 'package:duality/features/routing/domain/entities/rule_entity.dart';
import 'package:duality/features/routing/presentation/bloc/routing/routing_bloc.dart';
import 'package:duality/features/routing/presentation/widgets/rule_card.dart';
import 'package:duality/features/shared/presentation/widgets/text_badge.dart';
import 'package:duality/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:go_router/go_router.dart';

class SlidableRuleCard extends StatelessWidget {
  final RuleEntity rule;

  const SlidableRuleCard({
    super.key,
    required this.rule,
  });

  @override
  Widget build(BuildContext context) {
    final RoutingBloc bloc = context.read<RoutingBloc>();

    return Slidable(
      endActionPane: ActionPane(
        extentRatio: 0.2,
        motion: const ScrollMotion(),
        children: [
          const SizedBox(width: 8.0),
          SlidableAction(
            onPressed: (context) => bloc.add(RoutingEvent.deleteRule(rule.index)),
            icon: CustomIcon.delete,
            backgroundColor: AppColors.black,
            foregroundColor: AppColors.white,
            borderRadius: BorderRadius.circular(AppThemes.borderRadiusValue),
          ),
        ],
      ),
      child: RuleCard(
        rule: rule,
        badge: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: () => context.pushNamed(
            AppRoutes.createRule.name,
            extra: rule,
          ),
          child: TextBadge(
            title: S.current.customRoutingSettingsButton,
            backgroundColor: AppColors.white,
            foregraundColor: AppColors.black,
          ),
        ),
      ),
    );
  }
}
