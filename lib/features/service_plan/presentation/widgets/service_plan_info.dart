import 'package:duality/features/profile/data/models/limit.dart';
import 'package:duality/features/service_plan/domain/entities/vpn_connection_entity.dart';
import 'package:duality/features/service_plan/presentation/widgets/limit_progress_indicator.dart';
import 'package:duality/features/service_plan/presentation/widgets/time_and_speed.dart';
import 'package:flutter/material.dart';

class ServicePlanInfo extends StatelessWidget {
  final Limit? limits;
  final VpnConnectionEntity? vpnConnectionEntity;

  const ServicePlanInfo({
    super.key,
    this.limits,
    this.vpnConnectionEntity,
  });

  @override
  Widget build(BuildContext context) {
    // Use local variables for null promotion (no force unwrap)
    final limit = limits;
    final maxUsage = limit?.maxUsage;

    return Column(
      children: [
        if (limit != null && maxUsage != null) ...[
          LimitProgressIndicator(
            currentUsage: limit.currentUsage,
            maxUsage: maxUsage,
            nextReset: limit.nextReset,
          ),
          const SizedBox(height: 24.0),
        ] else
          const SizedBox(height: 53.0),
        TimeAndSpeed(vpnConnectionEntity: vpnConnectionEntity),
      ],
    );
  }
}
