part of 'package:duality/features/service_plan/domain/repositories/vpn_repository.dart';

@LazySingleton(as: VpnRepository)
class VpnRepositoryImpl implements VpnRepository {
  final VpnRemoteDatasource _vpnRemoteDatasource;
  final ExceptionToFailureConverter _converter;

  VpnRepositoryImpl(
    this._vpnRemoteDatasource,
    this._converter,
  );

  @override
  Future<Either<Failure, ConfigWithOutbound>> config(ConfigRequest configRequest) async {
    try {
      final ConfigWithOutbound response = await _vpnRemoteDatasource.config(configRequest);
      return Right(response);
    } on ApiException catch (e, s) {
      if (e.code == ApiErrorCodes.trafficNotAvailable) {
        return const Left(TrafficNotAvailableFailure());
      } else if (e.code == ApiErrorCodes.policyNotAccepted) {
        return const Left(NoVpnPrivacyPolicyFailure());
      }
      return Left(_converter.convert(e, s));
    } catch (e, s) {
      return Left(_converter.convert(e, s));
    }
  }
}
