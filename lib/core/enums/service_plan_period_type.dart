import 'package:duality/generated/l10n.dart';
import 'package:flutter/material.dart';

enum ServicePlanPeriodType {
  monthly,
  yearly;

  String text(BuildContext context) {
    switch (this) {
      case ServicePlanPeriodType.monthly:
        return S.of(context).subscriptionsSegmentMonthly;
      case ServicePlanPeriodType.yearly:
        return S.of(context).subscriptionsSegmentYearly;
    }
  }
}
