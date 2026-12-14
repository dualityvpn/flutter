import 'package:duality/core/navigation/app_routes.dart';
import 'package:duality/core/ui/assets_catalog.dart';
import 'package:duality/features/service_plan/presentation/widgets/drawer_menu_item.dart';
import 'package:duality/features/shared/presentation/widgets/text_badge.dart';
import 'package:duality/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class DrawerMenu extends StatelessWidget {
  const DrawerMenu({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        DrawerMenuItem(
          asset: AssetsCatalog.user,
          title: S.current.accountTitle,
          onPressed: () => context.goNamed(AppRoutes.profile.name),
        ),
        const Divider(
          height: 1,
          indent: 52.0,
          endIndent: 24.0,
        ),
        DrawerMenuItem(
          asset: AssetsCatalog.settings,
          title: S.current.settingsTitle,
          onPressed: () => context.goNamed(AppRoutes.settings.name),
        ),
        const Divider(
          height: 1,
          indent: 52.0,
          endIndent: 24.0,
        ),
        DrawerMenuItem(
          asset: AssetsCatalog.share,
          title: S.current.routerTitle,
          onPressed: () => context.goNamed(AppRoutes.routerSetup.name),
          badge: TextBadge(title: S.current.settingsNew),
        ),
        const Divider(
          height: 1,
          indent: 52.0,
          endIndent: 24.0,
        ),
        const Divider(
          height: 1,
          indent: 52.0,
          endIndent: 24.0,
        ),
      ],
    );
  }
}
