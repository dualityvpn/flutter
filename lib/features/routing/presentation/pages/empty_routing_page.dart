import 'package:duality/core/extensions/context_extension.dart';
import 'package:duality/core/navigation/app_routes.dart';
import 'package:duality/core/theme/app_styles_theme.dart';
import 'package:duality/core/theme/app_themes.dart';
import 'package:duality/core/ui/app_colors.dart';
import 'package:duality/features/routing/presentation/widgets/routing_card.dart';
import 'package:duality/features/shared/presentation/widgets/custom_app_bar.dart';
import 'package:duality/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class EmptyRoutingPage extends StatelessWidget {
  const EmptyRoutingPage({super.key});

  @override
  Widget build(BuildContext context) {
    final AppStylesTheme? styles = context.styles;

    return Theme(
      data: AppThemes.blackAndWhite,
      child: Scaffold(
        appBar: CustomAppBar(
          title: Text(S.current.routingRoutingTitle),
          leadingColor: AppColors.textBlack,
          isSubroute: true,
        ),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: CustomScrollView(
              slivers: [
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        S.current.networkCustomRoutingTitle,
                        style: styles?.titleMedium.copyWith(color: AppColors.textBlack),
                      ),
                      const SizedBox(height: 8.0),
                      Text(
                        S.current.networkCustomRoutingDescription,
                        style: styles?.bodyMedium.copyWith(color: AppColors.gray),
                      ),
                      const SizedBox(height: 24.0),
                      const RoutingCard(
                        backgroundColor: AppColors.inactiveGray,
                        iconColor: AppColors.gray,
                        titleColor: AppColors.gray,
                      ),
                      const Spacer(),
                      ElevatedButton(
                        onPressed: () => context.pushNamed(AppRoutes.createRule.name),
                        child: Text(S.current.routingCustomRoutingCreateNewRule),
                      ),
                      const SizedBox(height: 16.0),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
