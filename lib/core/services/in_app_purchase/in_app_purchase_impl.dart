part of 'package:duality/core/services/in_app_purchase/in_app_purchase.dart';

@LazySingleton(as: InAppPurchase)
class InAppPurchaseImpl implements InAppPurchase {
  final AdaptyService _adaptyService;
  final AppUser _appUser;

  InAppPurchaseImpl(
    this._adaptyService,
    this._appUser,
  );

  String? _subscriptionName;
  PurchaseEntity? _subscription;

  bool _initialized = false;

  @override
  Future<dynamic> init() async {
    final bool isAdaptyPlatform = Platform.isAndroid || Platform.isIOS;
    final String? userId = _appUser.profile?.userId;
    if (isAdaptyPlatform && !_initialized && (userId?.isNotEmpty ?? false)) {
      await _adaptyService.init(userId!);
      _initialized = true;
    }
  }

  @override
  String? get subscriptionName => _subscriptionName;

  @override
  PurchaseEntity get purchaseEntity => _subscription ?? const Free();
}
