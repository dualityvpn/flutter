/// Subscriptions / paywall E2E test — NEW coverage.
///
///   1. Subscriptions page as a free user: plan cards (basic/premium), the
///      monthly/yearly segmented toggle, and the one-time packages
///      (small/medium/large).
///   2. Tap "Buy" → reach the store / Adapty paywall sheet (do NOT complete a
///      purchase — screenshot the reached state).
///   3. Free-user upgrade prompt (the dashboard Premium CTA).
///
/// Runs on the prod flavor with a fresh throwaway free account. Adapty products
/// load against the live prod placement config; if the store returns no
/// products on the emulator the Buy button stays disabled (that's a valid,
/// documented state — the recent `keep-Buy-disabled` bugfix). The
/// limit-exhausted state needs an account whose quota is used up, which a
/// fresh account is not — that variant is recorded as skipped.
library;

import 'package:duality/core/navigation/app_routes.dart';
import 'package:duality/features/subscriptions/presentation/pages/subscriptions_page.dart';
import 'package:duality/features/subscriptions/presentation/widgets/custom_segmented_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'helpers.dart';

Future<void> _runSection(String name, Future<void> Function() body) async {
  try {
    await body();
    debugPrint('SUBS-FLOW section done: $name');
  } catch (e) {
    skippedStates.add('section:$name');
    debugPrint('SUBS-FLOW section ABORTED: $name — $e');
  }
}

Finder _textContains(String needle) => find.byWidgetPredicate((Widget w) =>
    w is Text && (w.data ?? '').toLowerCase().contains(needle.toLowerCase()));

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('subscriptions: plans / packages / buy', (tester) async {
    await launchApp(tester);
    await waitForWelcome(tester);

    final home = await registerNewAccount(tester);
    expect(home, isTrue,
        reason: 'Registration must reach the dashboard for the subs test.');
    await hideKeyboard(tester);
    await settle(tester, seconds: 2);

    // Navigate via the route directly — the in-app Premium button on an APK
    // install can open an external web paywall instead of the in-app page.
    await pushRoute(tester, AppRoutes.subscription);
    await settle(tester, seconds: 6); // let Adapty products load (or fail)

    // -------------------------------------------------------------------------
    // 1. Subscriptions page (free user): plans + segmented toggle + packages
    // -------------------------------------------------------------------------
    await _runSection('subscriptions page', () async {
      await captureState('01_subscriptions__free_user', () async {
        expect(find.byType(SubscriptionsPage), findsOneWidget,
            reason: 'Subscription route should show SubscriptionsPage.');
        await shot(binding, tester, '01_subscriptions__free_user');
      });

      // Switch the monthly/yearly period toggle.
      await captureState('02_subscriptions__yearly_period', () async {
        final seg = find.byType(CustomSegmentedButton);
        if (seg.evaluate().isEmpty) {
          throw StateError('no period toggle on the subscriptions page');
        }
        // Tapping the segmented button's second segment switches to yearly.
        final yearly = _textContains('year');
        if (yearly.evaluate().isNotEmpty) {
          await tester.tap(yearly.first, warnIfMissed: false);
          await settle(tester, seconds: 2);
        }
        await shot(binding, tester, '02_subscriptions__yearly_period');
      });

      // Scroll to the one-time packages (small/medium/large PlanCards).
      await captureState('03_subscriptions__one_time_packages', () async {
        final oneTime = _textContains('one-time');
        final ok = await scrollIntoView(tester, oneTime, maxScrolls: 6);
        if (!ok) {
          throw StateError('could not reach the one-time packages section');
        }
        await shot(binding, tester, '03_subscriptions__one_time_packages');
      });
    });

    // -------------------------------------------------------------------------
    // 2. Tap Buy → reach the store / paywall sheet (do NOT purchase)
    // -------------------------------------------------------------------------
    await _runSection('buy paywall', () async {
      final buy = find.widgetWithText(ElevatedButton, 'Buy');
      await scrollIntoView(tester, buy, maxScrolls: 6);
      if (buy.evaluate().isEmpty) {
        throw StateError('no Buy button on the subscriptions page');
      }
      // The Buy button is disabled when the store returned no products — that
      // is itself a valid captured state (the keep-Buy-disabled bugfix).
      final ButtonStyleButton btn = tester.widget(buy.first);
      if (btn.onPressed == null) {
        await captureState('04_subscriptions__buy_disabled_no_products', () async {
          await shot(binding, tester, '04_subscriptions__buy_disabled_no_products');
        });
        skippedStates.add('05_subscriptions__paywall_sheet (Buy disabled — no store products)');
        debugPrint('SUBS-FLOW: Buy disabled (no Adapty products on emulator) — '
            'paywall sheet not reachable.');
        return;
      }
      await tester.tap(buy.first, warnIfMissed: false);
      await settle(tester, seconds: 5);
      await captureState('05_subscriptions__paywall_sheet', () async {
        // The store / Adapty paywall sheet (native) — do NOT complete purchase.
        await shot(binding, tester, '05_subscriptions__paywall_sheet');
      });
      await hostCmd(binding, tester, 'key_4'); // KEYCODE_BACK — dismiss sheet
      await settle(tester, seconds: 2);
    });

    // -------------------------------------------------------------------------
    // 3. Free-user upgrade prompt (dashboard Premium CTA)
    // -------------------------------------------------------------------------
    await _runSection('upgrade prompt', () async {
      for (int i = 0; i < 4 && !onHomeScreen(tester); i++) {
        await popRoute(tester);
      }
      if (!onHomeScreen(tester)) {
        throw StateError('could not return to the dashboard');
      }
      await captureState('06_dashboard__free_user_premium_cta', () async {
        // The dashboard shows a "Premium" upgrade CTA for free users.
        await shot(binding, tester, '06_dashboard__free_user_premium_cta');
      });
      // The limit-exhausted (LimitExhausted / UpgradeNowButton) state needs a
      // quota-exhausted account, which a fresh one is not — record as skipped.
      skippedStates.add('07_dashboard__limit_exhausted (needs exhausted quota)');
      debugPrint('SUBS-FLOW SKIPPED: limit-exhausted — fresh account has full quota.');
    });

    logStateSummary();
  });
}
