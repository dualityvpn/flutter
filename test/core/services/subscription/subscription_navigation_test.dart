import 'package:duality/core/navigation/app_routes.dart';
import 'package:duality/core/services/installation/installation_service.dart';
import 'package:duality/core/services/logger/logger_service.dart';
import 'package:duality/core/services/magic_link/magic_link_service.dart';
import 'package:duality/core/services/subscription/subscription_navigation_service.dart';
import 'package:duality/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

class _MockInstallation extends Mock implements InstallationService {}

class _MockMagicLink extends Mock implements MagicLinkService {}

class _MockLogger extends Mock implements LoggerService {}

/// Every "Premium" / "Upgrade" button goes through SubscriptionNavigationService.
void main() {
  late _MockInstallation installation;
  late _MockMagicLink magicLink;
  late SubscriptionNavigationService service;

  setUpAll(() => S.load(const Locale('en')));

  setUp(() {
    installation = _MockInstallation();
    magicLink = _MockMagicLink();
    service = SubscriptionNavigationService(installation, magicLink, _MockLogger());
  });

  Future<void> pressBuy(WidgetTester tester) async {
    // The subscription route is a child route in the app (path without a leading slash).
    final router = GoRouter(routes: [
      GoRoute(
        path: '/',
        builder: (context, _) => Scaffold(
          body: TextButton(onPressed: () => service.navigateToSubscription(context), child: const Text('Premium')),
        ),
        routes: [
          GoRoute(
            path: AppRoutes.subscription.path,
            name: AppRoutes.subscription.name,
            builder: (_, _) => const Text('in-app subscription screen'),
          ),
        ],
      ),
    ]);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.tap(find.text('Premium'));
  }

  testWidgets('a store install opens the in-app subscription screen', (tester) async {
    when(() => installation.purchaseChannel()).thenAnswer((_) async => PurchaseChannel.store);
    await pressBuy(tester);
    await tester.pumpAndSettle();
    expect(find.text('in-app subscription screen'), findsOneWidget);
    verifyNever(() => magicLink.generateMagicLink());
  });

  testWidgets('a web-checkout install opens the checkout, shows progress meanwhile, never the store screen', (tester) async {
    when(() => installation.purchaseChannel()).thenAnswer((_) async => PurchaseChannel.webCheckout);
    when(() => magicLink.generateMagicLink()).thenAnswer((_) async {
      await Future<void>.delayed(const Duration(milliseconds: 50));
      return 'code';
    });
    when(() => magicLink.openAuthenticatedWebsite('code')).thenAnswer((_) async {});

    await pressBuy(tester);
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    await tester.pumpAndSettle(const Duration(milliseconds: 100));
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('in-app subscription screen'), findsNothing);
    verify(() => magicLink.openAuthenticatedWebsite('code')).called(1);
  });

  testWidgets('when the checkout cannot be opened, an error offers a retry', (tester) async {
    when(() => installation.purchaseChannel()).thenAnswer((_) async => PurchaseChannel.webCheckout);
    var attempts = 0;
    when(() => magicLink.generateMagicLink()).thenAnswer((_) async {
      attempts += 1;
      if (attempts == 1) throw Exception('no network');
      return 'code';
    });
    when(() => magicLink.openAuthenticatedWebsite(any())).thenAnswer((_) async {});

    await pressBuy(tester);
    await tester.pumpAndSettle();
    expect(find.text(S.current.commonRetry), findsOneWidget);

    await tester.tap(find.text(S.current.commonRetry));
    await tester.pumpAndSettle();
    expect(attempts, 2);
    verify(() => magicLink.openAuthenticatedWebsite('code')).called(1);
    expect(find.text(S.current.commonRetry), findsNothing);
  });
}
