import 'package:duality/core/errors/failure.dart';
import 'package:duality/core/exceptions/vpn_exceptions.dart';
import 'package:duality/core/services/vpn/vpn_interactor.dart';
import 'package:duality/core/usecases/usecases.dart';
import 'package:duality/features/service_plan/data/models/config_request.dart';
import 'package:duality/features/service_plan/domain/entities/connection_status.dart';
import 'package:duality/features/service_plan/domain/entities/vpn_config_version.dart';
import 'package:duality/features/service_plan/domain/repositories/vpn_repository.dart';
import 'package:injectable/injectable.dart';

/// Fetches the VPN configuration and connects with it: the one place that picks the
/// configuration version.
///
/// A connect starts with the version the repository remembers (the enhanced one at launch).
/// When that configuration does not connect, the connect goes on once with its fallback, the
/// previous configuration, and a fallback that connects is remembered for the rest of the app
/// process. A refusal the previous configuration would get as well (the account, the plan's
/// limits) and a connect the user stopped end the connect as they are.
@injectable
class ConnectVpnUseCase implements UseCase<void, ConfigRequest> {
  final VpnRepository _vpnRepository;
  final VPNInteractor _vpnInteractor;

  const ConnectVpnUseCase(
    this._vpnRepository,
    this._vpnInteractor,
  );

  @override
  Future<void> call(ConfigRequest params) async {
    try {
      await _connectOrFallBack(params, _vpnRepository.configVersion);
    } on ConfigUnreachableFailure catch (failure) {
      // No configuration could be fetched: the screen shows why, as for any other request
      throw failure.cause;
    }
  }

  Future<void> _connectOrFallBack(ConfigRequest params, VpnConfigVersion version) async {
    try {
      await _connect(params, version);
    } catch (error) {
      final VpnConfigVersion? fallback = version.fallback;
      if (fallback == null || !_fallsBack(error)) rethrow;
      await _connect(params, fallback);
      _vpnRepository.rememberConfigVersion(fallback);
    }
  }

  Future<void> _connect(ConfigRequest params, VpnConfigVersion version) async {
    final either = await _vpnRepository.config(params, version);
    final ConfigWithOutbound config = either.fold(
      (failure) => throw failure,
      (config) => config,
    );
    await _vpnInteractor.connect(config);
  }

  /// The configuration could not be fetched past the backend, or the tunnel it set up did not
  /// carry traffic in time.
  static bool _fallsBack(Object error) => switch (error) {
    ConfigUnreachableFailure() || ConnectionValidationException() || ConnectionTimeoutException() => true,
    _ => false,
  };
}
