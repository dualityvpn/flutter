part of 'package:duality/features/service_plan/domain/repositories/vpn_repository.dart';

@LazySingleton(as: VpnRepository)
class VpnRepositoryImpl implements VpnRepository {
  final VpnRemoteDatasource _vpnRemoteDatasource;
  final VpnConfigVersionInnerDatasource _configVersionInnerDatasource;
  final ExceptionToFailureConverter _converter;

  VpnRepositoryImpl(
    this._vpnRemoteDatasource,
    this._configVersionInnerDatasource,
    this._converter,
  );

  @override
  VpnConfigVersion get configVersion => _configVersionInnerDatasource.version;

  @override
  void rememberConfigVersion(VpnConfigVersion version) => _configVersionInnerDatasource.version = version;

  @override
  Future<Either<Failure, ConfigWithOutbound>> config(ConfigRequest configRequest, VpnConfigVersion version) async {
    try {
      final ConfigWithOutbound response = await _vpnRemoteDatasource.config(configRequest, version);
      return Right(response);
    } on ApiException catch (e, s) {
      if (e.code == ApiErrorCodes.trafficNotAvailable) {
        return const Left(TrafficNotAvailableFailure());
      } else if (e.code == ApiErrorCodes.policyNotAccepted) {
        return const Left(NoVpnPrivacyPolicyFailure());
      }
      return Left(_converter.convert(e, s));
    } catch (e, s) {
      final Failure failure = _converter.convert(e, s);
      return Left(_isUnreachable(e) ? ConfigUnreachableFailure(failure) : failure);
    }
  }

  /// The request did not get the backend's own answer: the connection failed, or the answer is
  /// not the backend's (an error page without its error body, a body that is not JSON). A 401
  /// is the account's, whatever its body; a cancelled request was cancelled on purpose.
  static bool _isUnreachable(Object exception) => switch (exception) {
    ConnectionErrorException() || BadResponseFormatException() => true,
    HttpMethodException(:final statusCode) => statusCode != HttpStatus.unauthorized,
    DioException(:final type) => type != DioExceptionType.cancel,
    _ => false,
  };
}
