import 'package:duality/core/services/app_user/app_user.dart';
import 'package:duality/core/services/location/touch_service.dart';
import 'package:duality/core/services/vpn/vpn_service.dart';
import 'package:duality/features/network/presentation/bloc/network_bloc.dart';
import 'package:duality/features/servers/data/datasources/inner/servers_inner_datasource.dart';
import 'package:duality/features/servers/domain/usecases/change_request_config.dart';
import 'package:duality/features/service_plan/domain/entities/config_request_entity.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockVpnService extends Mock implements VpnService {}

class MockChangeRequestConfigUseCase extends Mock implements ChangeRequestConfigUseCase {}

class MockServersInnerDatasource extends Mock implements ServersInnerDatasource {}

class MockTouchService extends Mock implements TouchService {}

class MockAppUser extends Mock implements AppUser {}

class MockConfigRequestEntity extends Mock implements ConfigRequestEntity {}

void main() {
  group('NetworkBloc', () {
    late MockTouchService touchService;
    late MockAppUser appUser;
    late MockConfigRequestEntity configRequest;
    late MockChangeRequestConfigUseCase changeRequestConfig;
    late NetworkBloc bloc;

    setUpAll(() => registerFallbackValue(MockConfigRequestEntity()));

    setUp(() {
      touchService = MockTouchService();
      appUser = MockAppUser();
      configRequest = MockConfigRequestEntity();
      changeRequestConfig = MockChangeRequestConfigUseCase();
      when(() => appUser.configRequestEntity).thenReturn(configRequest);
      when(() => touchService.init()).thenAnswer((_) async {});
      bloc = NetworkBloc(
        MockVpnService(),
        changeRequestConfig,
        MockServersInnerDatasource(),
        touchService,
        appUser,
      );
    });

    tearDown(() => bloc.close());

    Future<NetworkState> initialised() async {
      bloc.add(const NetworkEvent.init());
      return bloc.stream.firstWhere((state) => !state.isLoading);
    }

    test('an unknown country disables the switch and asks the backend again', () async {
      when(() => touchService.countryCode).thenReturn(null);

      final NetworkState state = await initialised();

      expect(state.settingsEnabled, isFalse);
      expect(state.countryCode, isNull);
      expect(state.excludeVpnTraffic, isFalse);
      verify(() => touchService.init()).called(1);
    });

    test('the switch cannot be turned on while the country is unknown', () async {
      when(() => touchService.countryCode).thenReturn(null);
      await initialised();

      bloc.add(const NetworkEvent.switchExcludeVpnTraffic());
      final NetworkState state = await bloc.stream.firstWhere((state) => !state.isLoading);

      expect(state.excludeVpnTraffic, isFalse);
      verifyNever(() => changeRequestConfig.call(any()));
    });

    test('a known country enables the switch with the saved state for that country', () async {
      when(() => touchService.countryCode).thenReturn('DE');
      when(() => configRequest.getExcludeVpnTraffic('DE')).thenReturn(true);

      final NetworkState state = await initialised();

      expect(state.settingsEnabled, isTrue);
      expect(state.countryCode, 'DE');
      expect(state.excludeVpnTraffic, isTrue);
      verifyNever(() => touchService.init());
    });
  });
}
