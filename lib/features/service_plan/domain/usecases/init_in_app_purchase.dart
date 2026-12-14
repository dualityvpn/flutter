import 'package:dartz/dartz.dart';
import 'package:duality/core/errors/failure.dart';
import 'package:duality/core/services/in_app_purchase/in_app_purchase.dart';
import 'package:duality/core/usecases/usecases.dart';
import 'package:injectable/injectable.dart';

@injectable
class InitInAppPurchaseUseCase implements UseCase<void, Null> {
  final InAppPurchase _inAppPurchase;

  const InitInAppPurchaseUseCase(this._inAppPurchase);

  @override
  Future<Either<Failure, void>> call(Null params) async {
    await _inAppPurchase.init();
    return const Right(null);
  }
}
