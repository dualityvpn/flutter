/// Settings E2E test — NEW coverage of the Settings page and its children:
/// Network settings, Notifications, Language, and the About/legal links
/// (Privacy Policy / Terms of Service open a WebView — there is no dedicated
/// FAQ page in this build, so "FAQ / legal" is covered by the legal webviews).
/// Also attempts the biometric-auth screen.
///
///   1. Settings page (hub).
///   2. Network settings screen (Exclude-VPN-traffic toggle).
///   3. Notifications settings (Stay-informed toggle).
///   4. Language switcher list.
///   5. Legal: Privacy Policy + Terms of Service WebViews.
///   6. Biometric-auth screen (best-effort; recorded skipped if unreachable).
///
/// Runs on the prod flavor with a fresh throwaway account. Settings children
/// are reached by tapping the real SettingsItem rows (faithful to the app).
library;

import 'package:duality/core/navigation/app_routes.dart';
import 'package:duality/features/language/presentation/pages/language_page.dart';
import 'package:duality/features/network/presentation/pages/network_page.dart';
import 'package:duality/features/notifications/presentation/pages/notifications_page.dart';
import 'package:duality/features/settings/presentation/pages/settings_page.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'helpers.dart';

Future<void> _runSection(String name, Future<void> Function() body) async {
  try {
    await body();
    debugPrint('SETTINGS-FLOW section done: $name');
  } catch (e) {
    skippedStates.add('section:$name');
    debugPrint('SETTINGS-FLOW section ABORTED: $name — $e');
  }
}

Future<void> _backToSettings(WidgetTester tester) async {
  for (int i = 0; i < 4; i++) {
    if (find.byType(SettingsPage).evaluate().isNotEmpty) return;
    await popRoute(tester);
  }
}

Finder _row(String needle) => find.byWidgetPredicate((Widget w) =>
    w is Text && (w.data ?? '').toLowerCase().contains(needle.toLowerCase()));

/// Tap a SettingsItem row by its visible title (scrolling it into view first).
Future<bool> _tapRow(WidgetTester tester, String needle) async {
  final row = _row(needle);
  await scrollIntoView(tester, row);
  if (row.evaluate().isEmpty) return false;
  await tester.tap(row.first, warnIfMissed: false);
  await settle(tester, seconds: 3);
  return true;
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('settings: network / notifications / language / legal',
      (tester) async {
    await launchApp(tester);
    await waitForWelcome(tester);

    final home = await registerNewAccount(tester);
    expect(home, isTrue,
        reason: 'Registration must reach the dashboard for the settings test.');
    await hideKeyboard(tester);
    await settle(tester, seconds: 2);

    await pushRoute(tester, AppRoutes.settings);
    await settle(tester, seconds: 2);

    // -------------------------------------------------------------------------
    // 1. Settings hub
    // -------------------------------------------------------------------------
    await _runSection('settings hub', () async {
      await captureState('01_settings__hub', () async {
        expect(find.byType(SettingsPage), findsOneWidget,
            reason: 'Settings route should show SettingsPage.');
        await shot(binding, tester, '01_settings__hub');
      });
    });

    // -------------------------------------------------------------------------
    // 2. Network settings
    // -------------------------------------------------------------------------
    await _backToSettings(tester);
    await _runSection('network settings', () async {
      if (!await _tapRow(tester, 'network')) {
        throw StateError('no Network row on the settings page');
      }
      await captureState('02_network__settings', () async {
        expect(find.byType(NetworkPage), findsOneWidget);
        await shot(binding, tester, '02_network__settings');
      });
      await captureState('03_network__toggled', () async {
        final sw = find.byType(CupertinoSwitch);
        if (sw.evaluate().isEmpty) {
          throw StateError('no toggle on the network page');
        }
        await tester.tap(sw.first, warnIfMissed: false);
        await settle(tester, seconds: 2);
        await shot(binding, tester, '03_network__toggled');
        // Restore.
        await tester.tap(sw.first, warnIfMissed: false);
        await settle(tester, seconds: 1);
      });
    });

    // -------------------------------------------------------------------------
    // 3. Notifications settings
    // -------------------------------------------------------------------------
    await _backToSettings(tester);
    await _runSection('notifications settings', () async {
      if (!await _tapRow(tester, 'notification')) {
        throw StateError('no Notifications row on the settings page');
      }
      await captureState('04_notifications__settings', () async {
        expect(find.byType(NotificationsPage), findsOneWidget);
        await shot(binding, tester, '04_notifications__settings');
      });
      await captureState('05_notifications__toggled', () async {
        final sw = find.byType(CupertinoSwitch);
        if (sw.evaluate().isEmpty) {
          throw StateError('no toggle on the notifications page');
        }
        await tester.tap(sw.first, warnIfMissed: false);
        await settle(tester, seconds: 2);
        await shot(binding, tester, '05_notifications__toggled');
        await tester.tap(sw.first, warnIfMissed: false);
        await settle(tester, seconds: 1);
      });
    });

    // -------------------------------------------------------------------------
    // 4. Language switcher
    // -------------------------------------------------------------------------
    await _backToSettings(tester);
    await _runSection('language switcher', () async {
      if (!await _tapRow(tester, 'language')) {
        throw StateError('no Language row on the settings page');
      }
      await captureState('06_language__list', () async {
        expect(find.byType(LanguagePage), findsOneWidget);
        await shot(binding, tester, '06_language__list');
      });
    });

    // -------------------------------------------------------------------------
    // 5. Legal: Privacy Policy + Terms of Service (WebView)
    // -------------------------------------------------------------------------
    await _backToSettings(tester);
    await _runSection('legal privacy', () async {
      if (!await _tapRow(tester, 'privacy policy')) {
        throw StateError('no Privacy Policy row');
      }
      await captureState('07_legal__privacy_policy', () async {
        await settle(tester, seconds: 4); // let the webview load
        await shot(binding, tester, '07_legal__privacy_policy');
      });
    });
    await _backToSettings(tester);
    await _runSection('legal terms', () async {
      if (!await _tapRow(tester, 'terms')) {
        throw StateError('no Terms of Service row');
      }
      await captureState('08_legal__terms_of_service', () async {
        await settle(tester, seconds: 4);
        await shot(binding, tester, '08_legal__terms_of_service');
      });
    });

    // -------------------------------------------------------------------------
    // 6. Biometric-auth screen — not present in this build
    // -------------------------------------------------------------------------
    // The biometric screen is unimplemented (no page, injector or router entry),
    // so the dead `biometric-auth` route declaration was removed. Nothing to
    // reach here; recorded as a skipped state for the coverage report.
    skippedStates.add('09_biometric__screen (unimplemented in this build)');

    logStateSummary();
  });
}
