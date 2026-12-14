/// Localization sweep E2E test — welcome + dashboard + subscriptions + profile
/// in en/de/ru/ja. The `__<locale>` suffix of each shot marks it for a check
/// for English leakage.
///
/// Runs on the prod flavor with a fresh throwaway account (needed for the
/// logged-in screens). The in-app locale is switched via AppBloc.changeLocale
/// (no restart). English (`en`) is restored at the end.
library;

import 'package:duality/core/navigation/app_routes.dart';
import 'package:duality/features/auth/presentation/pages/welcome_page.dart';
import 'package:duality/features/profile/presentation/pages/profile_page.dart';
import 'package:duality/features/subscriptions/presentation/pages/subscriptions_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'helpers.dart';

const List<String> _locales = ['en', 'de', 'ru', 'ja'];

Future<void> _runSection(String name, Future<void> Function() body) async {
  try {
    await body();
    debugPrint('L10N-SWEEP section done: $name');
  } catch (e) {
    skippedStates.add('section:$name');
    debugPrint('L10N-SWEEP section ABORTED: $name — $e');
  }
}

/// Screenshot [screen] in every locale, restoring `en` afterwards.
Future<void> _sweep(
  IntegrationTestWidgetsFlutterBinding binding,
  WidgetTester tester,
  int startN,
  String screen,
) async {
  int n = startN;
  try {
    for (final code in _locales) {
      final name = '${n.toString().padLeft(2, '0')}_${screen}__$code';
      await captureState(name, () async {
        await setLocale(tester, code);
        await settle(tester, seconds: 2);
        await shot(binding, tester, name);
      });
      n++;
    }
  } finally {
    await setLocale(tester, 'en');
  }
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('localization sweep: welcome/dashboard/subscriptions/profile',
      (tester) async {
    await launchApp(tester);
    await waitForWelcome(tester);

    // -------------------------------------------------------------------------
    // 1. Welcome (logged out) × locales
    // -------------------------------------------------------------------------
    await _runSection('welcome locales', () async {
      for (int i = 0; i < 4; i++) {
        if (find.byType(WelcomePage).evaluate().isNotEmpty) break;
        await popRoute(tester);
      }
      expect(find.byType(WelcomePage), findsOneWidget);
      await _sweep(binding, tester, 10, 'welcome');
    });

    // -------------------------------------------------------------------------
    // Register a fresh account for the logged-in screens.
    // -------------------------------------------------------------------------
    final home = await registerNewAccount(tester);
    expect(home, isTrue,
        reason: 'Registration must reach the dashboard for the l10n sweep.');
    await hideKeyboard(tester);
    await settle(tester, seconds: 2);

    // -------------------------------------------------------------------------
    // 2. Dashboard × locales
    // -------------------------------------------------------------------------
    await _runSection('dashboard locales', () async {
      if (!onHomeScreen(tester)) throw StateError('not on the dashboard');
      await _sweep(binding, tester, 20, 'dashboard');
    });

    // -------------------------------------------------------------------------
    // 3. Subscriptions × locales
    // -------------------------------------------------------------------------
    await _runSection('subscriptions locales', () async {
      await pushRoute(tester, AppRoutes.subscription);
      await settle(tester, seconds: 5);
      expect(find.byType(SubscriptionsPage), findsOneWidget);
      await _sweep(binding, tester, 30, 'subscriptions');
      await popRoute(tester);
    });

    // -------------------------------------------------------------------------
    // 4. Profile × locales
    // -------------------------------------------------------------------------
    await _runSection('profile locales', () async {
      await pushRoute(tester, AppRoutes.profile);
      await settle(tester, seconds: 3);
      expect(find.byType(ProfilePage), findsOneWidget);
      await _sweep(binding, tester, 40, 'profile');
      await popRoute(tester);
    });

    logStateSummary();
  });
}
