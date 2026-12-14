import 'package:adapty_flutter/adapty_flutter.dart';
import 'package:duality/core/services/adapty/adapty_service.dart';
import 'package:duality/features/subscriptions/domain/usecases/load_products.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockAdaptyService extends Mock implements AdaptyService {}

class MockAdaptyPaywall extends Mock implements AdaptyPaywall {}

class MockAdaptyPaywallProduct extends Mock implements AdaptyPaywallProduct {}

void main() {
  group('LoadProuctsUseCase', () {
    late MockAdaptyService mockAdaptyService;
    late LoadProuctsUseCase useCase;

    final premiumPaywall = MockAdaptyPaywall();
    final basicPaywall = MockAdaptyPaywall();
    final premiumProduct = MockAdaptyPaywallProduct();
    final basicProduct = MockAdaptyPaywallProduct();

    setUpAll(() {
      registerFallbackValue(AdaptyPaywallFetchPolicy.reloadRevalidatingCacheData);
      registerFallbackValue(MockAdaptyPaywall());
      registerFallbackValue(Duration.zero);
    });

    setUp(() {
      mockAdaptyService = MockAdaptyService();
      useCase = LoadProuctsUseCase(mockAdaptyService);

      when(() => mockAdaptyService.placementsIds).thenReturn(['Premium', 'Basic']);
      when(
        () => mockAdaptyService.waitUntilActivated(timeout: any(named: 'timeout')),
      ).thenAnswer((_) async => true);
      when(() => mockAdaptyService.callGetPaywall('Premium', any(), any())).thenAnswer((_) async => premiumPaywall);
      when(() => mockAdaptyService.callGetPaywall('Basic', any(), any())).thenAnswer((_) async => basicPaywall);
      when(() => mockAdaptyService.callGetPaywallProducts(premiumPaywall)).thenAnswer((_) async => [premiumProduct]);
      when(() => mockAdaptyService.callGetPaywallProducts(basicPaywall)).thenAnswer((_) async => [basicProduct]);
    });

    /// Runs the use case to the end, letting the pauses between attempts elapse.
    Future<Map<AdaptyPaywall, List<AdaptyPaywallProduct>>> load(WidgetTester tester) async {
      final result = useCase.call();
      for (int i = 0; i < LoadProuctsUseCase.maxAttempts; i++) {
        await tester.pump(const Duration(seconds: 5));
      }
      return result;
    }

    testWidgets('returns products after the first attempt when everything loads', (tester) async {
      final products = await load(tester);

      expect(products, {
        premiumPaywall: [premiumProduct],
        basicPaywall: [basicProduct],
      });
      verify(() => mockAdaptyService.callGetPaywall('Premium', any(), any())).called(1);
    });

    testWidgets('waits for Adapty activation before asking for products', (tester) async {
      await load(tester);

      verifyInOrder([
        () => mockAdaptyService.waitUntilActivated(timeout: any(named: 'timeout')),
        () => mockAdaptyService.callGetPaywall('Premium', any(), any()),
      ]);
    });

    testWidgets('does not ask for products when Adapty is not activated in time', (tester) async {
      when(
        () => mockAdaptyService.waitUntilActivated(timeout: any(named: 'timeout')),
      ).thenAnswer((_) async => false);

      final products = await load(tester);

      expect(products, isEmpty);
      verifyNever(() => mockAdaptyService.callGetPaywall(any(), any(), any()));
    });

    testWidgets('retries until products are loaded', (tester) async {
      int attempt = 0;
      when(() => mockAdaptyService.callGetPaywall('Premium', any(), any())).thenAnswer(
        (_) async => ++attempt < 3 ? null : premiumPaywall,
      );
      when(() => mockAdaptyService.callGetPaywall('Basic', any(), any())).thenAnswer((_) async => null);

      final products = await load(tester);

      expect(products, {
        premiumPaywall: [premiumProduct],
      });
      verify(() => mockAdaptyService.callGetPaywall('Premium', any(), any())).called(3);
    });

    testWidgets('gives up with an empty result after the last attempt', (tester) async {
      when(() => mockAdaptyService.callGetPaywall(any(), any(), any())).thenAnswer((_) async => null);

      final products = await load(tester);

      expect(products, isEmpty);
      verify(
        () => mockAdaptyService.callGetPaywall('Premium', any(), any()),
      ).called(LoadProuctsUseCase.maxAttempts);
    });

    testWidgets('does not retry when only some placements fail', (tester) async {
      when(() => mockAdaptyService.callGetPaywallProducts(basicPaywall)).thenAnswer((_) async => null);

      final products = await load(tester);

      expect(products, {
        premiumPaywall: [premiumProduct],
      });
      verify(() => mockAdaptyService.callGetPaywall('Basic', any(), any())).called(1);
    });
  });
}
