import 'dart:io';

import 'package:duality/core/services/adapty/adapty_service.dart';
import 'package:duality/core/services/app_user/app_user.dart';
import 'package:duality/features/subscriptions/domain/entities/purchase_entity.dart';
import 'package:injectable/injectable.dart';

part 'package:duality/core/services/in_app_purchase/in_app_purchase_impl.dart';

abstract interface class InAppPurchase {
  Future<dynamic> init();

  String? get subscriptionName;

  PurchaseEntity get purchaseEntity;
}
