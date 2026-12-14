import 'package:duality/core/enums/storage_units.dart';
import 'package:duality/core/formatters/date_formatter.dart';
import 'package:duality/features/service_plan/presentation/widgets/plan_limit_text_for_free.dart';
import 'package:duality/features/service_plan/presentation/widgets/traffic_progress_indicator.dart';
import 'package:flutter/material.dart';

class LimitProgressIndicator extends StatelessWidget {
  final int currentUsage;
  final int maxUsage;
  final DateTime? nextReset;
  final bool isFreeUser;

  const LimitProgressIndicator({
    super.key,
    required this.currentUsage,
    required this.maxUsage,
    this.nextReset,
    this.isFreeUser = false,
  });

  @override
  Widget build(BuildContext context) {
    final double maxUsageInGb = maxUsage / 1024 / 1024 / 1024;
    final double currentUsageInGb = currentUsage / 1024 / 1024 / 1024;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: 8.0,
      children: [
        PlanLimitTextForFree(
          currentUsage: currentUsageInGb,
          maxUsage: maxUsageInGb,
          unitsOfMeasurement: StorageUnits.gb.units(context),
          nextReset: nextReset == null
              ? null
              : DateFormatter.inDaysOrHours(
                  context,
                  date: nextReset!,
                ),
        ),
        TrafficProgressIndicator(percent: currentUsage / maxUsage),
      ],
    );
  }
}
