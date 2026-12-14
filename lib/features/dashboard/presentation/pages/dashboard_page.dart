import 'package:duality/core/di/injectable.dart';
import 'package:duality/core/extensions/context_extension.dart';
import 'package:duality/core/navigation/app_routes.dart';
import 'package:duality/core/theme/app_styles_theme.dart';
import 'package:duality/core/ui/app_colors.dart';
import 'package:duality/core/ui/assets_catalog.dart';
import 'package:duality/features/auth/presentation/widgets/scaffold_background.dart';
import 'package:duality/features/dashboard/domain/repositories/dashboard_repository.dart';
import 'package:duality/features/dashboard/presentation/widgets/dashboard_info.dart';
import 'package:duality/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  late final DashboardRepository dashboardRepository;

  @override
  void initState() {
    super.initState();
    dashboardRepository = getIt<DashboardRepository>();
  }

  @override
  Widget build(BuildContext context) {
    final AppStylesTheme? styles = context.styles;

    return Scaffold(
      body: ScaffoldBackground(
        asset: AssetsCatalog.dashboardBackground,
        fit: BoxFit.contain,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 50.0),
                Text(
                  S.current.dashboardWelcomeTitle,
                  textAlign: TextAlign.center,
                  style: styles?.displayLarge.copyWith(color: AppColors.white),
                ),
                const Spacer(),
                const DashboardInfo(),
                const SizedBox(height: 24.0),
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: ElevatedButton(
                    onPressed: () {
                      dashboardRepository.save();
                      context.goNamed(AppRoutes.main.name);
                    },
                    child: Text(S.current.commonContinue),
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
