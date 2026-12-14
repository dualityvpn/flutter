import 'package:adapty_flutter/adapty_flutter.dart';
import 'package:duality/core/services/adapty/adapty_service.dart';
import 'package:injectable/injectable.dart';

@injectable
class PurchaseUseCase {
  final AdaptyService _adaptyService;

  const PurchaseUseCase(this._adaptyService);

  Future<AdaptyPurchaseResult?> call(AdaptyPaywallProduct product) async =>
      await _adaptyService.callMakePurchase(product, null);
}
