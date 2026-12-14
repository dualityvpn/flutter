part of 'package:duality/features/referral/domain/repositories/code_repository.dart';

@LazySingleton(as: CodeRepository)
class CodeRepositoryImpl implements CodeRepository {
  final ReferralRemoteDatasource _referralRemoteDatasource;
  final ExceptionToFailureConverter _converter;

  CodeRepositoryImpl(
    this._referralRemoteDatasource,
    this._converter,
  );

  @override
  Future<Either<Failure, RedeemedCodeEntity>> redeem(String code) async {
    try {
      final redeemed = await _referralRemoteDatasource.redeemCode(code);
      return Right(redeemed.toEntity());
    } catch (e, s) {
      return Left(_converter.convert(e, s));
    }
  }
}
