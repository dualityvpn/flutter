import 'dart:ui';

import 'package:duality/core/navigation/app_routes.dart';
import 'package:duality/core/theme/app_themes.dart';
import 'package:duality/core/ui/assets_catalog.dart';
import 'package:duality/features/service_plan/presentation/widgets/drawer_menu.dart';
import 'package:duality/features/shared/presentation/widgets/app_bar_leading_button.dart';
import 'package:duality/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class AppDrawer extends StatelessWidget {
  const AppDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: MediaQuery.sizeOf(context).width * 0.69,
      child: Drawer(
        child: BackdropFilter(
          filter: ImageFilter.blur(
            sigmaX: 70,
            sigmaY: 70,
          ),
          child: DecoratedBox(
            decoration: const BoxDecoration(
              image: DecorationImage(
                image: AssetImage(AssetsCatalog.hand),
                alignment: Alignment.bottomCenter,
              ),
            ),
            child: SafeArea(
              child: Column(
                children: [
                  const AppBarLeadingButton(),
                  const SizedBox(height: 12.0),
                  const DrawerMenu(),
                  const SizedBox(height: 47.0),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24.0),
                    child: ElevatedButton(
                      style: elevatedButtonBlack,
                      onPressed: () => context.goNamed(AppRoutes.referral.name),
                      child: Text(S.current.referralTitle),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
