import 'package:duality/generated/l10n.dart';
import 'package:flutter/material.dart';

enum SubscriptionType {
  free,
  basic,
  premium,
  package,
}

extension SubscriptionTypeExtension on SubscriptionType {
  String typeTitle(BuildContext context) {
    switch (this) {
      case SubscriptionType.free:
        return S.of(context).accountSubscriptionSubscriptionTypeFree;
      case SubscriptionType.basic:
        return S.of(context).accountSubscriptionSubscriptionTypeBasic;
      case SubscriptionType.premium:
      case SubscriptionType.package:
        return S.of(context).commonPremium;
    }
  }

  String typeDescription(BuildContext context) {
    switch (this) {
      case SubscriptionType.free:
      case SubscriptionType.basic:
      case SubscriptionType.premium:
        return S.of(context).accountSubscriptionDescriptionSubscriptionPlan;
      case SubscriptionType.package:
        return S.of(context).accountSubscriptionDescriptionPackage;
    }
  }

  String? buttonTitle(BuildContext context) {
    switch (this) {
      case SubscriptionType.free:
      case SubscriptionType.basic:
      case SubscriptionType.package:
        return S.of(context).selectedServerUpgradeButtonTitle;
      case SubscriptionType.premium:
        return null;
    }
  }

  String? dateDescription(BuildContext context) {
    switch (this) {
      case SubscriptionType.free:
        return S.of(context).accountSubscriptionDescriptionNextReset;
      case SubscriptionType.basic:
      case SubscriptionType.premium:
        return S.of(context).accountSubscriptionDescriptionRenewalDate;
      case SubscriptionType.package:
        return null;
    }
  }
}
