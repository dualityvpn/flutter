import 'package:dio/dio.dart';
import 'package:duality/core/constants/api_error_codes.dart';
import 'package:duality/core/constants/api_routes.dart';
import 'package:duality/core/errors/failure.dart';
import 'package:duality/core/exceptions/api_exception.dart';
import 'package:duality/core/exceptions/exception_to_failure_converter.dart';
import 'package:duality/core/exceptions/http_exceptions.dart';
import 'package:duality/core/exceptions/vpn_exceptions.dart';
import 'package:duality/core/services/crash_reporting/no_crash_reporter.dart';
import 'package:duality/core/services/http/auth_http_service.dart';
import 'package:duality/core/services/vpn/vpn_interactor.dart';
import 'package:duality/features/service_plan/data/datasources/inner/vpn_config_version_inner_datasource.dart';
import 'package:duality/features/service_plan/data/datasources/remote/vpn_remote_datasource.dart';
import 'package:duality/features/service_plan/data/models/config_request.dart';
import 'package:duality/features/service_plan/domain/entities/connection_status.dart';
import 'package:duality/features/service_plan/domain/entities/vpn_config_version.dart';
import 'package:duality/features/service_plan/domain/repositories/vpn_repository.dart';
import 'package:duality/features/service_plan/domain/usecases/connect_vpn.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:talker_flutter/talker_flutter.dart';

class MockAuthHttpService extends Mock implements AuthHttpService {}

class MockVPNInteractor extends Mock implements VPNInteractor {}

class MockTalker extends Mock implements Talker {}

class MockConfigRequest extends Mock implements ConfigRequest {}

void main() {
  group('ConnectVpnUseCase', () {
    late MockAuthHttpService http;
    late MockVPNInteractor interactor;
    late VpnConfigVersionInnerDatasource versionDatasource;
    late ConnectVpnUseCase connectVpn;

    final request = MockConfigRequest();

    setUpAll(() {
      registerFallbackValue(const ConfigWithOutbound(outboundSettings: {}));
    });

    setUp(() {
      http = MockAuthHttpService();
      interactor = MockVPNInteractor();
      versionDatasource = VpnConfigVersionInnerDatasource();
      connectVpn = ConnectVpnUseCase(
        VpnRepositoryImpl(
          VpnRemoteDatasourceImpl(http),
          versionDatasource,
          ExceptionToFailureConverter(MockTalker(), const NoCrashReporter()),
        ),
        interactor,
      );
      when(() => request.toJson()).thenReturn({});
      when(() => interactor.connect(any())).thenAnswer((_) async {});
    });

    /// The configuration a route answers with: its config_id names the route.
    void answers(String route) => when(() => http.post<dynamic>(route, data: any(named: 'data'))).thenAnswer(
      (_) async => Response(
        data: {
          'data': {'config_id': route},
        },
        statusCode: 200,
        requestOptions: RequestOptions(),
      ),
    );

    void fails(String route, Object error) =>
        when(() => http.post<dynamic>(route, data: any(named: 'data'))).thenThrow(error);

    /// The tunnel set up with the configuration of [route] ends with [error].
    void tunnelFails(String route, Object error) => when(
      () => interactor.connect(any(that: predicate<ConfigWithOutbound>((config) => config.configId == route))),
    ).thenThrow(error);

    void verifyConnectedWith(String route) => verify(
      () => interactor.connect(any(that: predicate<ConfigWithOutbound>((config) => config.configId == route))),
    ).called(1);

    void verifyRequested(String route, int times) {
      if (times == 0) {
        verifyNever(() => http.post<dynamic>(route, data: any(named: 'data')));
      } else {
        verify(() => http.post<dynamic>(route, data: any(named: 'data'))).called(times);
      }
    }

    test('a launch starts with the v4 configuration', () {
      expect(VpnConfigVersionInnerDatasource().version, VpnConfigVersion.v4);
    });

    test('connects with v4 when it works and does not ask for v3', () async {
      answers(ApiRoutes.configV4);

      await connectVpn(request);

      verifyConnectedWith(ApiRoutes.configV4);
      verifyRequested(ApiRoutes.configV3, 0);
      expect(versionDatasource.version, VpnConfigVersion.v4);
    });

    test('a non-JSON answer to the v4 request falls back to v3', () async {
      when(() => http.post<dynamic>(ApiRoutes.configV4, data: any(named: 'data'))).thenAnswer(
        (_) async => Response(data: '<html>gateway</html>', statusCode: 200, requestOptions: RequestOptions()),
      );
      answers(ApiRoutes.configV3);

      await connectVpn(request);

      verifyConnectedWith(ApiRoutes.configV3);
    });

    group('falls back to v3 when the v4 request', () {
      final Map<String, Object> unreachable = {
        'has no connection': ConnectionErrorException(),
        'times out': DioException(requestOptions: RequestOptions(), type: DioExceptionType.connectionTimeout),
        'fails on TLS': DioException(requestOptions: RequestOptions(), type: DioExceptionType.badCertificate),
        'gets a 403 page without the error body': HttpMethodException(message: 'Forbidden', statusCode: 403),
        'gets a 404 page without the error body': HttpMethodException(message: 'Not Found', statusCode: 404),
        'gets a 502 page without the error body': HttpMethodException(message: 'Bad Gateway', statusCode: 502),
        'gets a body that is not JSON': BadResponseFormatException(),
      };

      unreachable.forEach((name, error) {
        test(name, () async {
          fails(ApiRoutes.configV4, error);
          answers(ApiRoutes.configV3);

          await connectVpn(request);

          verifyConnectedWith(ApiRoutes.configV3);
          expect(versionDatasource.version, VpnConfigVersion.v3);
        });
      });
    });

    group('falls back to v3 when the v4 tunnel', () {
      final Map<String, Object> tunnelFailures = {
        'fails the touch validation': ConnectionValidationException('touch timed out'),
        'does not connect in time': ConnectionTimeoutException('timed out', const Duration(seconds: 30)),
      };

      tunnelFailures.forEach((name, error) {
        test(name, () async {
          answers(ApiRoutes.configV4);
          answers(ApiRoutes.configV3);
          tunnelFails(ApiRoutes.configV4, error);

          await connectVpn(request);

          verifyConnectedWith(ApiRoutes.configV3);
          expect(versionDatasource.version, VpnConfigVersion.v3);
        });
      });
    });

    group('does not fall back when the v4 request', () {
      final Map<String, (Object, Matcher)> refusals = {
        'gets a 401 without the error body': (
          HttpMethodException(message: 'Unauthorized', statusCode: 401),
          isA<MessageFailure>(),
        ),
        'is unauthorized after a failed token refresh': (
          UnauthorizedHttpException(),
          isA<UnauthorizedServerFailure>(),
        ),
        'is refused for the traffic limit': (
          ApiException('limit', code: ApiErrorCodes.trafficNotAvailable, title: 'limit'),
          isA<TrafficNotAvailableFailure>(),
        ),
        'is refused for the privacy policy': (
          ApiException('policy', code: ApiErrorCodes.policyNotAccepted, title: 'policy'),
          isA<NoVpnPrivacyPolicyFailure>(),
        ),
        'is refused with any other error body': (
          ApiException('suspended', code: 4999, title: 'suspended'),
          isA<MessageFailure>(),
        ),
        'is rate limited': (TooManyRequestsHttpException(), isA<TooManyAttemptsFailure>()),
        'is cancelled': (
          DioException(requestOptions: RequestOptions(), type: DioExceptionType.cancel),
          isA<MessageFailure>(),
        ),
      };

      refusals.forEach((name, refusal) {
        final (error, failure) = refusal;
        test(name, () async {
          fails(ApiRoutes.configV4, error);
          answers(ApiRoutes.configV3);

          await expectLater(connectVpn(request), throwsA(failure));

          verifyRequested(ApiRoutes.configV3, 0);
          verifyNever(() => interactor.connect(any()));
          expect(versionDatasource.version, VpnConfigVersion.v4);
        });
      });
    });

    group('does not fall back when the user', () {
      final Map<String, Object> userActions = {
        'disconnects during the connect': ConnectionCancelledException('cancelled'),
        'leaves the app during the connect': AppBackgroundException('backgrounded'),
      };

      userActions.forEach((name, error) {
        test(name, () async {
          answers(ApiRoutes.configV4);
          answers(ApiRoutes.configV3);
          tunnelFails(ApiRoutes.configV4, error);

          await expectLater(connectVpn(request), throwsA(same(error)));

          verifyRequested(ApiRoutes.configV3, 0);
          expect(versionDatasource.version, VpnConfigVersion.v4);
        });
      });
    });

    test('a v3 fallback that fails too ends with its error and is not remembered', () async {
      answers(ApiRoutes.configV4);
      answers(ApiRoutes.configV3);
      tunnelFails(ApiRoutes.configV4, ConnectionValidationException('v4'));
      final v3Error = ConnectionTimeoutException('v3', const Duration(seconds: 30));
      tunnelFails(ApiRoutes.configV3, v3Error);

      await expectLater(connectVpn(request), throwsA(same(v3Error)));

      expect(versionDatasource.version, VpnConfigVersion.v4);
    });

    test('with no configuration reachable the screen gets the cause, not the wrapper', () async {
      fails(ApiRoutes.configV4, ConnectionErrorException());
      fails(ApiRoutes.configV3, ConnectionErrorException());

      await expectLater(connectVpn(request), throwsA(isA<NoInternetFailure>()));

      verifyNever(() => interactor.connect(any()));
      expect(versionDatasource.version, VpnConfigVersion.v4);
    });

    test('after a v3 fallback connected, later connects go straight to v3', () async {
      fails(ApiRoutes.configV4, HttpMethodException(message: 'Forbidden', statusCode: 403));
      answers(ApiRoutes.configV3);
      await connectVpn(request);

      await connectVpn(request);

      verifyRequested(ApiRoutes.configV4, 1);
      verifyRequested(ApiRoutes.configV3, 2);
    });

    test('a connect that starts with v3 does not fall back further', () async {
      versionDatasource.version = VpnConfigVersion.v3;
      answers(ApiRoutes.configV3);
      final error = ConnectionValidationException('v3');
      tunnelFails(ApiRoutes.configV3, error);

      await expectLater(connectVpn(request), throwsA(same(error)));

      verifyRequested(ApiRoutes.configV3, 1);
      verifyRequested(ApiRoutes.configV4, 0);
    });
  });
}
