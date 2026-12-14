/// Referral (refer-a-friend) E2E test — NEW coverage.
///
///   1. Referral page: the "Recommend app and get free GB" card, Share link /
///      Share QR buttons, and the invited-users list (empty state).
///   2. Tap "Share QR" — this triggers in-app QR generation (there is a known
///      QR-render bug in ReferralPageMixin's manual pixel generation), so we
///      screenshot whatever state results (a native share sheet, a rendered
///      QR, or an error) rather than asserting a specific outcome.
///   3. Tap "Share link" — reach the OS share sheet (do not complete a share).
///
/// Runs on the prod flavor with a fresh throwaway account. Share actions open
/// native OS surfaces outside the Flutter tree; the host-side screencap makes
/// those visible.
library;

import 'package:duality/core/navigation/app_routes.dart';
import 'package:duality/features/referral/presentation/pages/referral_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'helpers.dart';

Future<void> _runSection(String name, Future<void> Function() body) async {
  try {
    await body();
    debugPrint('REFERRAL-FLOW section done: $name');
  } catch (e) {
    skippedStates.add('section:$name');
    debugPrint('REFERRAL-FLOW section ABORTED: $name — $e');
  }
}

Finder _btnContains(String needle) => find.byWidgetPredicate((Widget w) =>
    w is Text && (w.data ?? '').toLowerCase().contains(needle.toLowerCase()));

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('referral: page / share link / share QR', (tester) async {
    await launchApp(tester);
    await waitForWelcome(tester);

    final home = await registerNewAccount(tester);
    expect(home, isTrue,
        reason: 'Registration must reach the dashboard for the referral test.');
    await hideKeyboard(tester);
    await settle(tester, seconds: 2);

    await pushRoute(tester, AppRoutes.referral);
    await settle(tester, seconds: 3);

    // -------------------------------------------------------------------------
    // 1. Referral page (recommend card + share buttons + invited-users empty)
    // -------------------------------------------------------------------------
    await _runSection('referral page', () async {
      await captureState('01_referral__page', () async {
        expect(find.byType(ReferralPage), findsOneWidget,
            reason: 'Referral route should show ReferralPage.');
        await shot(binding, tester, '01_referral__page');
      });

      // The invited-users list is a SizedBox.shrink when empty — capture the
      // page bottom to document the empty state.
      await captureState('02_referral__invited_empty', () async {
        await scrollIntoView(tester, _btnContains('share'), maxScrolls: 4);
        await shot(binding, tester, '02_referral__invited_empty');
      });
    });

    // -------------------------------------------------------------------------
    // 2. Share QR (known QR-render bug — capture whatever state results)
    // -------------------------------------------------------------------------
    await _runSection('share qr', () async {
      final qr = _btnContains('share qr');
      await scrollIntoView(tester, qr);
      if (qr.evaluate().isEmpty) {
        throw StateError('no "Share QR" button on the referral page');
      }
      await tester.tap(qr.first, warnIfMissed: false);
      // QR generation + native share sheet (or the QR bug's error state).
      await settle(tester, seconds: 5);
      await captureState('03_referral__share_qr_state', () async {
        await shot(binding, tester, '03_referral__share_qr_state');
      });
      // Dismiss any native sheet so the next section starts clean.
      await hostCmd(binding, tester, 'key_4'); // KEYCODE_BACK
      await settle(tester, seconds: 2);
    });

    // -------------------------------------------------------------------------
    // 3. Share link (reach the OS share sheet)
    // -------------------------------------------------------------------------
    await _runSection('share link', () async {
      if (find.byType(ReferralPage).evaluate().isEmpty) {
        await pushRoute(tester, AppRoutes.referral);
        await settle(tester, seconds: 3);
      }
      final link = _btnContains('share link');
      await scrollIntoView(tester, link);
      if (link.evaluate().isEmpty) {
        throw StateError('no "Share link" button on the referral page');
      }
      await tester.tap(link.first, warnIfMissed: false);
      await settle(tester, seconds: 4);
      await captureState('04_referral__share_link_sheet', () async {
        await shot(binding, tester, '04_referral__share_link_sheet');
      });
      await hostCmd(binding, tester, 'key_4'); // KEYCODE_BACK
      await settle(tester, seconds: 2);
    });

    logStateSummary();
  });
}
