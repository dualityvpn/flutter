import 'package:duality/core/enums/vpn_connection_type.dart';
import 'package:duality/core/navigation/app_routes.dart';
import 'package:duality/features/profile/domain/entities/limits_entity.dart';
import 'package:duality/features/routing/domain/entities/rule_entity.dart';
import 'package:duality/features/service_plan/domain/entities/config_request_entity.dart';
import 'package:duality/features/service_plan/domain/entities/vpn_connection_entity.dart';
import 'package:duality/features/service_plan/presentation/widgets/limit_exhausted.dart';
import 'package:duality/features/service_plan/presentation/widgets/rule_settings.dart';
import 'package:duality/features/service_plan/presentation/widgets/server_settings.dart';
import 'package:duality/features/service_plan/presentation/widgets/service_plan_info.dart';
import 'package:flutter/material.dart';

class ServicePlanContent extends StatelessWidget {
  final VpnConnectionType vpnConnectionType;
  final AppRoutes routingPage;
  final VoidCallback? switchVpn;
  final ConfigRequestEntity? configRequestEntity;
  final LimitsEntity? limits;
  final VpnConnectionEntity? vpnConnectionEntity;

  const ServicePlanContent({
    super.key,
    required this.vpnConnectionType,
    required this.routingPage,
    required this.switchVpn,
    required this.configRequestEntity,
    this.limits,
    this.vpnConnectionEntity,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 16.0),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: ServicePlanInfo(
              limits: limits?.limits,
              vpnConnectionEntity: vpnConnectionEntity,
            ),
          ),
          if ((limits?.isSuspended ?? false) ||
              ((limits?.limits.maxUsage ?? 0) <= (limits?.limits.currentUsage ?? 0) &&
                  limits?.limits.maxUsage != null))
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.0),
              child: LimitExhausted(),
            ),
          const Spacer(),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: configRequestEntity is RuleEntity
                ? RuleSettings(rule: configRequestEntity as RuleEntity)
                : ServerSettings(
                    server: configRequestEntity?.server,
                    status: vpnConnectionType,
                    routingPage: routingPage,
                  ),
          ),
          const SizedBox(height: 16.0),
          Padding(
            padding: const EdgeInsets.only(
              left: 16.0,
              right: 16.0,
              bottom: 16.0,
            ),
            child: ElevatedButton(
              onPressed: switchVpn,
              child: Text(vpnConnectionType.buttonText(context)),
            ),
          ),
        ],
      ),
    );
  }
}
