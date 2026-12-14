part of 'package:duality/features/accept_privacy_policy/domain/repositories/accept_privacy_policy_repository.dart';

@LazySingleton(as: AcceptPrivacyPolicyRepository)
class AcceptPrivacyPolicyRepositoryImpl implements AcceptPrivacyPolicyRepository {
  final AcceptPrivacyPolicyRemoteDatasource _acceptPrivacyPolicyRemoteDatasource;
  final ExceptionToFailureConverter _converter;

  AcceptPrivacyPolicyRepositoryImpl(this._acceptPrivacyPolicyRemoteDatasource, this._converter);

  @override
  Future<Either<Failure, bool>> acceptPrivacyPolicy() async {
    try {
      final AcceptPrivacyPolicyResponse response = await _acceptPrivacyPolicyRemoteDatasource.acceptPrivacyPolicy();
      return Right(response.isAcceptedTos && response.isAcceptedPrivacyPolicy);
    } catch (e, s) {
      return Left(_converter.convert(e, s));
    }
  }
}
