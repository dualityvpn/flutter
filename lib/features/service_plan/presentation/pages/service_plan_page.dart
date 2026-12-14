import 'package:duality/core/di/injectable.dart';
import 'package:duality/core/enums/vpn_connection_type.dart';
import 'package:duality/core/errors/failure.dart';
import 'package:duality/core/navigation/app_routes.dart';
import 'package:duality/core/services/app_user/app_user.dart';
import 'package:duality/core/services/paywall/paywall_presentation_service.dart';
import 'package:duality/core/ui/app_colors.dart';
import 'package:duality/core/ui/assets_catalog.dart';
import 'package:duality/features/service_plan/domain/entities/config_request_entity.dart';
import 'package:duality/features/service_plan/presentation/bloc/service_plan_bloc.dart';
import 'package:duality/features/service_plan/presentation/widgets/app_drawer.dart';
import 'package:duality/features/service_plan/presentation/widgets/burger_button.dart';
import 'package:duality/features/service_plan/presentation/widgets/no_internet_connection.dart';
import 'package:duality/features/service_plan/presentation/widgets/premium_button.dart';
import 'package:duality/features/service_plan/presentation/widgets/scaffold_background_image.dart';
import 'package:duality/features/service_plan/presentation/widgets/service_plan_content.dart';
import 'package:duality/features/shared/presentation/widgets/custom_app_bar.dart';
import 'package:duality/features/shared/presentation/widgets/custom_loading_indicator.dart';
import 'package:duality/features/shared/presentation/widgets/error_alert_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:internet_connection_checker_plus/internet_connection_checker_plus.dart';

part 'package:duality/features/service_plan/presentation/pages/mixin/service_plan_mixin.dart';

class ServicePlanPage extends StatefulWidget {
  const ServicePlanPage({super.key});

  @override
  State<ServicePlanPage> createState() => _ServicePlanPageState();
}

class _ServicePlanPageState extends State<ServicePlanPage> with ServicePlanMixin {
  @override
  Widget build(BuildContext context) {
    final appUser = getIt<AppUser>();

    return BlocConsumer<ServicePlanBloc, ServicePlanState>(
      listenWhen: listenWhen,
      listener: listener,
      builder: (context, state) => Scaffold(
        key: _scaffoldKey,
        extendBodyBehindAppBar: true,
        appBar: CustomAppBar(
          leading: const Align(
            alignment: AlignmentDirectional.centerStart,
            child: BurgerButton(),
          ),
          actions: (state.profile?.status.isPremium ?? appUser.isPremium)
              ? null
              : [
                  const Align(
                    alignment: AlignmentDirectional.topEnd,
                    child: PremiumButton(),
                  ),
                  const SizedBox(width: 16.0),
                ],
        ),
        body: Stack(
          children: [
            ScaffoldBackgroundImage(
              flexTop: 196,
              flexBottom: 214,
              color: state.vpnConnectionType == VpnConnectionType.connected ? AppColors.white : AppColors.black,
              asset: AssetsCatalog.vpnBackground,
            ),
            state.isLoading
                ? const CustomLoadingIndicator(color: AppColors.white)
                : ServicePlanContent(
                    vpnConnectionType: state.vpnConnectionType,
                    routingPage: state.routingPage,
                    switchVpn: switchVpn(
                      configEntity: state.configEntity,
                      vpnConnectionType: state.vpnConnectionType,
                      isPremium: state.profile?.status.isPremium ?? appUser.isPremium,
                      isSuspended: state.limits?.isSuspended ?? false,
                    ),
                    limits: state.limits,
                    configRequestEntity: state.configEntity,
                    vpnConnectionEntity: state.vpnConnectionEntity,
                  ),
          ],
        ),
        drawer: const AppDrawer(),
      ),
    );
  }
}
