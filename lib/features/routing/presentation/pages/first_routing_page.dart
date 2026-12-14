import 'package:duality/core/di/injectable.dart';
import 'package:duality/core/navigation/app_routes.dart';
import 'package:duality/core/ui/assets_catalog.dart';
import 'package:duality/features/auth/presentation/widgets/scaffold_background.dart';
import 'package:duality/features/routing/domain/repositories/routing_repository.dart';
import 'package:duality/features/routing/presentation/widgets/routing_card.dart';
import 'package:duality/features/shared/presentation/widgets/custom_app_bar.dart';
import 'package:duality/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class FirstRoutingPage extends StatelessWidget {
  const FirstRoutingPage({super.key});

  @override
  Widget build(BuildContext context) {
    getIt<RoutingRepository>().save(AppRoutes.routingEmpty.name);
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: CustomAppBar(
        isSubroute: true,
        title: Text(S.current.routingRoutingTitle),
      ),
      body: ScaffoldBackground(
        imageAlignment: Alignment.topCenter,
        padding: const EdgeInsetsGeometry.only(top: 40.0),
        asset: AssetsCatalog.twoHands,
        fit: BoxFit.contain,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: CustomScrollView(
              slivers: [
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Spacer(),
                      const RoutingCard(),
                      const SizedBox(height: 32.0),
                      ElevatedButton(
                        onPressed: () => context.pushNamed(AppRoutes.createRule.name),
                        child: Text(S.current.routingOnboardingButtonTitle),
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
