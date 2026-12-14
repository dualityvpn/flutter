import 'package:dartz/dartz.dart';
import 'package:duality/core/errors/failure.dart';
import 'package:duality/core/usecases/usecases.dart';
import 'package:duality/features/referral/domain/entities/redeemed_code_entity.dart';
import 'package:duality/features/referral/domain/repositories/code_repository.dart';
import 'package:injectable/injectable.dart';

@injectable
class RedeemCodeUseCase
    implements UseCase<Either<Failure, RedeemedCodeEntity>, String> {
  final CodeRepository _codeRepository;

  const RedeemCodeUseCase(this._codeRepository);

  @override
  Future<Either<Failure, RedeemedCodeEntity>> call(String code) async =>
      await _codeRepository.redeem(code);
}
