import 'package:adapty_flutter/adapty_flutter.dart';
import 'package:duality/core/services/installation/installation_service.dart';
import 'package:duality/core/services/logger/logger_service.dart';
import 'package:duality/core/services/magic_link/magic_link_service.dart';
import 'package:duality/features/servers/data/datasources/inner/servers_inner_datasource.dart';
import 'package:duality/features/service_plan/presentation/bloc/service_plan_bloc.dart';
import 'package:duality/features/subscriptions/domain/usecases/load_products.dart';
import 'package:duality/features/subscriptions/domain/usecases/purchase.dart';
import 'package:duality/features/subscriptions/presentation/bloc/subscriptions_bloc.dart';
import 'package:duality/generated/product_config.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockLoadProuctsUseCase extends Mock implements LoadProuctsUseCase {}

class MockPurchaseUseCase extends Mock implements PurchaseUseCase {}

class MockInstallationService extends Mock implements InstallationService {}

class MockMagicLinkService extends Mock implements MagicLinkService {}

class MockLoggerService extends Mock implements LoggerService {}

class MockAdaptyPaywall extends Mock implements AdaptyPaywall {}

class MockAdaptyPaywallProduct extends Mock implements AdaptyPaywallProduct {}

class MockAdaptyPurchaseResultSuccess extends Mock implements AdaptyPurchaseResultSuccess {}

void main() {
  group('SubscriptionsBloc', () {
    late MockLoadProuctsUseCase mockLoadProductsUseCase;
    late MockPurchaseUseCase mockPurchaseUseCase;
    late ServersInnerDatasource serversInnerDatasource;
    late SubscriptionsBloc bloc;
    late List<ServicePlanEvent> servicePlanEvents;

    final product = MockAdaptyPaywallProduct();

    MockAdaptyPaywallProduct storeProduct(ConfigProduct configProduct) {
      final storeProduct = MockAdaptyPaywallProduct();
      when(() => storeProduct.vendorProductId).thenReturn(configProduct.storeProductId);
      return storeProduct;
    }

    setUpAll(() {
      registerFallbackValue(MockAdaptyPaywallProduct());
    });

    setUp(() {
      when(() => product.vendorProductId).thenReturn(ConfigProduct.premiumMonthly.storeProductId);
      mockLoadProductsUseCase = MockLoadProuctsUseCase();
      mockPurchaseUseCase = MockPurchaseUseCase();
      serversInnerDatasource = ServersInnerDatasource();
      servicePlanEvents = [];
      serversInnerDatasource.onStream.listen(servicePlanEvents.add);

      final mockInstallationService = MockInstallationService();
      when(() => mockInstallationService.isInstalledFromApk()).thenAnswer((_) async => false);
      when(() => mockInstallationService.purchaseChannel()).thenAnswer((_) async => PurchaseChannel.store);

      bloc = SubscriptionsBloc(
        mockLoadProductsUseCase,
        mockPurchaseUseCase,
        serversInnerDatasource,
        mockInstallationService,
        MockMagicLinkService(),
        MockLoggerService(),
      );
    });

    tearDown(() async {
      await bloc.close();
      await serversInnerDatasource.serversStream.close();
    });

    /// Lets the bloc finish handling the events added so far.
    Future<void> settle() => Future<void>.delayed(Duration.zero);

    Future<void> buyWithResult(AdaptyPurchaseResult? result) async {
      when(() => mockPurchaseUseCase.call(any())).thenAnswer((_) async => result);
      bloc.add(SubscriptionsEvent.buy(product));
      await settle();
    }

    group('buy', () {
      test('a successful purchase refreshes the subscription info and navigates', () async {
        await buyWithResult(MockAdaptyPurchaseResultSuccess());

        expect(bloc.state.shouldUpdateProfile, isTrue);
        expect(bloc.state.notice, isNull);
        expect(bloc.state.isLoading, isFalse);
        expect(servicePlanEvents, [const ServicePlanEvent.updateSubscriptionInfo()]);
      });

      test('a failed purchase shows an error and stays on the page', () async {
        await buyWithResult(null);

        expect(bloc.state.notice, SubscriptionsNotice.purchaseFailed);
        expect(bloc.state.shouldUpdateProfile, isFalse);
        expect(bloc.state.isLoading, isFalse);
        expect(servicePlanEvents, isEmpty);
      });

      test('a cancelled purchase does nothing', () async {
        await buyWithResult(AdaptyPurchaseResultUserCancelled());

        expect(bloc.state.notice, isNull);
        expect(bloc.state.shouldUpdateProfile, isFalse);
        expect(bloc.state.isLoading, isFalse);
        expect(servicePlanEvents, isEmpty);
      });

      test('a pending purchase tells the user it is being processed and stays on the page', () async {
        await buyWithResult(AdaptyPurchaseResultPending());

        expect(bloc.state.notice, SubscriptionsNotice.purchasePending);
        expect(bloc.state.shouldUpdateProfile, isFalse);
        expect(bloc.state.isLoading, isFalse);
        expect(servicePlanEvents, isEmpty);
      });

      test('a second failure in a row is announced again', () async {
        final List<SubscriptionsNotice?> notices = [];
        final subscription = bloc.stream.map((state) => state.notice).listen(notices.add);

        await buyWithResult(null);
        await buyWithResult(null);
        await subscription.cancel();

        expect(
          notices.where((notice) => notice == SubscriptionsNotice.purchaseFailed),
          hasLength(2),
        );
        expect(notices, contains(null));
      });
    });

    group('loadProducts', () {
      test('marks loading as failed when no products were loaded', () async {
        when(() => mockLoadProductsUseCase.call()).thenAnswer((_) async => {});

        bloc.add(const SubscriptionsEvent.loadProducts());
        await settle();

        expect(bloc.state.productsLoadFailed, isTrue);
        expect(bloc.state.isLoading, isFalse);
        expect(bloc.state.products, isEmpty);
      });

      test('does not report a failure before loading has finished', () async {
        expect(bloc.state.productsLoadFailed, isFalse);

        when(() => mockLoadProductsUseCase.call()).thenAnswer((_) async {
          await Future<void>.delayed(const Duration(milliseconds: 50));
          return {};
        });
        bloc.add(const SubscriptionsEvent.loadProducts());
        await settle();

        expect(bloc.state.isLoading, isTrue);
        expect(bloc.state.productsLoadFailed, isFalse);

        await Future<void>.delayed(const Duration(milliseconds: 100));
        expect(bloc.state.productsLoadFailed, isTrue);
      });

      test('a retry after a failure loads the products and clears the failure', () async {
        when(() => mockLoadProductsUseCase.call()).thenAnswer((_) async => {});
        bloc.add(const SubscriptionsEvent.loadProducts());
        await settle();
        expect(bloc.state.productsLoadFailed, isTrue);

        when(() => mockLoadProductsUseCase.call()).thenAnswer(
          (_) async => {
            MockAdaptyPaywall(): [product],
          },
        );
        bloc.add(const SubscriptionsEvent.loadProducts());
        await settle();

        expect(bloc.state.productsLoadFailed, isFalse);
        expect(bloc.state.products, [product]);
      });

      test('offers only subscriptions, not one-time data packages', () async {
        final premiumMonthly = storeProduct(ConfigProduct.premiumMonthly);
        final basicYearly = storeProduct(ConfigProduct.basicYearly);
        when(() => mockLoadProductsUseCase.call()).thenAnswer(
          (_) async => {
            MockAdaptyPaywall(): [premiumMonthly, storeProduct(ConfigProduct.bandwidthSmall)],
            MockAdaptyPaywall(): [storeProduct(ConfigProduct.bandwidthLarge), basicYearly],
          },
        );

        bloc.add(const SubscriptionsEvent.loadProducts());
        await settle();

        expect(bloc.state.products, [premiumMonthly, basicYearly]);
        expect(bloc.state.productsLoadFailed, isFalse);
      });

      test('marks loading as failed when only data packages were loaded', () async {
        when(() => mockLoadProductsUseCase.call()).thenAnswer(
          (_) async => {
            MockAdaptyPaywall(): [storeProduct(ConfigProduct.bandwidthMedium)],
          },
        );

        bloc.add(const SubscriptionsEvent.loadProducts());
        await settle();

        expect(bloc.state.products, isEmpty);
        expect(bloc.state.productsLoadFailed, isTrue);
      });

      test('marks loading as failed when the use case throws', () async {
        when(() => mockLoadProductsUseCase.call()).thenThrow(Exception('boom'));

        bloc.add(const SubscriptionsEvent.loadProducts());
        await settle();

        expect(bloc.state.productsLoadFailed, isTrue);
        expect(bloc.state.isLoading, isFalse);
      });
    });
  });

  test('an install that pays on the website opens the checkout and never buys through the store', () async {
    final installation = MockInstallationService();
    final magicLink = MockMagicLinkService();
    final purchase = MockPurchaseUseCase();
    final servers = ServersInnerDatasource();
    when(() => installation.purchaseChannel()).thenAnswer((_) async => PurchaseChannel.webCheckout);
    when(() => magicLink.generateMagicLink()).thenAnswer((_) async => 'one-time-code');
    when(() => magicLink.openAuthenticatedWebsite(any())).thenAnswer((_) async {});
    final webBloc = SubscriptionsBloc(MockLoadProuctsUseCase(), purchase, servers, installation, magicLink, MockLoggerService());
    final product = MockAdaptyPaywallProduct();

    webBloc.add(SubscriptionsEvent.buy(product));
    await Future<void>.delayed(const Duration(milliseconds: 10));

    verify(() => magicLink.openAuthenticatedWebsite('one-time-code')).called(1);
    verifyNever(() => purchase.call(any()));
    await webBloc.close();
    await servers.serversStream.close();
  });
}
