import 'package:duality/core/extensions/context_extension.dart';
import 'package:duality/core/navigation/app_routes.dart';
import 'package:duality/core/theme/app_styles_theme.dart';
import 'package:duality/core/theme/app_themes.dart';
import 'package:duality/core/ui/app_colors.dart';
import 'package:duality/features/routing/domain/entities/rule_entity.dart';
import 'package:duality/features/routing/presentation/bloc/routing/routing_bloc.dart';
import 'package:duality/features/routing/presentation/widgets/slidable_rule_card.dart';
import 'package:duality/features/shared/presentation/widgets/custom_app_bar.dart';
import 'package:duality/features/shared/presentation/widgets/page_body.dart';
import 'package:duality/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

class RulesPage extends StatelessWidget {
  const RulesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final AppStylesTheme? styles = context.styles;

    return BlocBuilder<RoutingBloc, RoutingState>(
      builder: (context, state) {
        return Theme(
          data: AppThemes.blackAndWhite,
          child: PageBody(
            isLoading: state.isLoading,
            child: Scaffold(
              appBar: CustomAppBar(
                title: Text(S.current.routingRoutingTitle),
                leadingColor: AppColors.textBlack,
                isSubroute: true,
              ),
              body: SafeArea(
                child: state.isLoading
                    ? const SizedBox.shrink()
                    : state.rules.isEmpty
                    ? Center(
                        child: Text(
                          S.current.routingEmptyList,
                          style: styles?.titleLarge,
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.all(16.0),
                        itemBuilder: (BuildContext context, int index) {
                          final RuleEntity rule = state.rules[index];

                          return SlidableRuleCard(rule: rule);
                        },
                        separatorBuilder: (BuildContext context, int index) => const SizedBox(height: 12.0),
                        itemCount: state.rules.length,
                      ),
              ),
              bottomNavigationBar: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.only(
                    left: 16.0,
                    right: 16.0,
                    bottom: 16.0,
                  ),
                  child: ElevatedButton(
                    onPressed: () => context.pushNamed(AppRoutes.createRule.name),
                    child: Text(S.current.routingOnboardingButtonTitle),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
