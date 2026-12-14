import 'package:adapty_flutter/adapty_flutter.dart';
import 'package:duality/core/services/adapty/adapty_service.dart';
import 'package:duality/core/services/appsflyer/appsflyer_service.dart';
import 'package:duality/core/services/install_source/install_source_service.dart';
import 'package:duality/core/services/logger/logger_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockAdapty extends Mock implements Adapty {}

class MockAdaptyUI extends Mock implements AdaptyUI {}

class MockLoggerService extends Mock implements LoggerService {}

class MockAppsFlyerService extends Mock implements AppsFlyerService {}

class MockInstallSourceService extends Mock implements InstallSourceService {}

class MockAdaptyPaywallProduct extends Mock implements AdaptyPaywallProduct {}

void main() {
  group('AdaptyService', () {
    late MockAdapty mockAdapty;
    late MockLoggerService mockLoggerService;
    late AdaptyService service;

    final product = MockAdaptyPaywallProduct();

    setUpAll(() {
      registerFallbackValue(MockAdaptyPaywallProduct());
      registerFallbackValue(StackTrace.empty);
    });

    setUp(() {
      mockAdapty = MockAdapty();
      mockLoggerService = MockLoggerService();
      service = AdaptyServiceImpl(
        mockAdapty,
        MockAdaptyUI(),
        mockLoggerService,
        MockAppsFlyerService(),
        MockInstallSourceService(),
      );

      when(() => product.paywallName).thenReturn('Premium paywall');
      when(() => product.vendorProductId).thenReturn('premium_monthly');
    });

    AdaptyOperationException reportedFailure() =>
        verify(
              () => mockLoggerService.handle(
                captureAny(),
                stackTrace: any(named: 'stackTrace'),
                msg: any(named: 'msg'),
              ),
            ).captured.single
            as AdaptyOperationException;

    void stubMakePurchase(Object error) => when(
      () => mockAdapty.makePurchase(
        product: any(named: 'product'),
        parameters: any(named: 'parameters'),
      ),
    ).thenThrow(error);

    test('a failed purchase returns null and is reported with product and error code', () async {
      stubMakePurchase(const AdaptyError('billing unavailable', AdaptyErrorCode.billingUnavailable, null));

      final result = await service.callMakePurchase(product, null);

      expect(result, isNull);
      final failure = reportedFailure();
      expect(failure.operation, 'makePurchase');
      expect(failure.productId, 'premium_monthly');
      expect(failure.code, AdaptyErrorCode.billingUnavailable);
    });

    test('a payment cancelled by the user is a cancelled result and is not reported', () async {
      stubMakePurchase(const AdaptyError('cancelled', AdaptyErrorCode.paymentCancelled, null));

      final result = await service.callMakePurchase(product, null);

      expect(result, isA<AdaptyPurchaseResultUserCancelled>());
      verifyNever(
        () => mockLoggerService.handle(
          any(),
          stackTrace: any(named: 'stackTrace'),
          msg: any(named: 'msg'),
        ),
      );
    });

    test('a failed paywall request returns null and is reported with placement and error code', () async {
      when(
        () => mockAdapty.getPaywall(
          placementId: any(named: 'placementId'),
          locale: any(named: 'locale'),
          fetchPolicy: any(named: 'fetchPolicy'),
          loadTimeout: any(named: 'loadTimeout'),
        ),
      ).thenThrow(const AdaptyError('not activated', AdaptyErrorCode.notActivated, null));

      final paywall = await service.callGetPaywall(
        'Premium',
        null,
        AdaptyPaywallFetchPolicy.reloadRevalidatingCacheData,
      );

      expect(paywall, isNull);
      final failure = reportedFailure();
      expect(failure.operation, 'getPaywall');
      expect(failure.placementId, 'Premium');
      expect(failure.code, AdaptyErrorCode.notActivated);
      expect(failure.toString(), contains('placement: Premium'));
      expect(failure.toString(), contains('code: ${AdaptyErrorCode.notActivated}'));
    });

    test('waitUntilActivated gives up with false when Adapty is never activated', () async {
      final activated = await service.waitUntilActivated(timeout: const Duration(milliseconds: 20));

      expect(activated, isFalse);
      expect(reportedFailure().operation, 'waitUntilActivated');
    });
  });
}
