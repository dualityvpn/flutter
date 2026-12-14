/// Login-flow E2E test: reach the dashboard by LOGGING IN with the persistent
/// E2E account (E2E_EMAIL / E2E_PASSWORD dart-defines, see "Test data" in
/// docs/E2E_TESTING.md) instead of registering
/// a new one, then try several connect-flow variations.
///
///   1. welcome → "Log in" → email+password → dashboard
///      (fallback: if the account doesn't exist yet, register it with exactly
///      those credentials — one-time bootstrap)
///   2. Connect flow variations, each screenshot named for the state it shows:
///      (a) default server connect
///      (b) change server (pick a different, non-premium country) → connect
///      (c) Routing options page (toggle if available) → connect
///      (d) Network options page (toggle a switch) → connect, then restore
///
/// VPN may not fully establish on an emulator (no native tun) — the resulting
/// error/permission states are valid captures and are named accurately.
/// Capture-and-continue: a failed flow records a skip, the rest still runs.
library;

import 'package:duality/core/navigation/app_routes.dart';
import 'package:duality/features/accept_privacy_policy/presentation/pages/accept_vpn_privacy_policy_page.dart';
import 'package:duality/features/auth/presentation/pages/welcome_page.dart';
import 'package:duality/features/servers/presentation/widgets/server_item.dart';
import 'package:duality/features/service_plan/presentation/widgets/network_button.dart';
import 'package:duality/features/service_plan/presentation/widgets/routing_button.dart';
import 'package:duality/features/shared/presentation/widgets/error_alert_dialog.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'helpers.dart';

Future<void> _dismissErrorDialog(WidgetTester tester) async {
  if (find.byType(ErrorAlertDialog).evaluate().isNotEmpty) {
    Navigator.of(appContext(tester), rootNavigator: true).pop();
    await settle(tester, seconds: 1);
  }
}

Future<void> _backToWelcome(WidgetTester tester) async {
  await _dismissErrorDialog(tester);
  for (int i = 0; i < 3; i++) {
    if (find.byType(WelcomePage).evaluate().isNotEmpty) return;
    await popRoute(tester);
  }
}

/// Pop pushed sub-pages until the dashboard (route root) is visible again.
Future<void> _backToHome(WidgetTester tester) async {
  await _dismissErrorDialog(tester);
  for (int i = 0; i < 3; i++) {
    if (onHomeScreen(tester)) return;
    await popRoute(tester);
  }
}

Finder _connectBtn() => find.widgetWithText(ElevatedButton, 'Connect');

/// Tap Connect, ride through the accept-VPN-privacy page (first connect only)
/// and the native permission dialog (best-effort keyevents), and screenshot
/// the transient + terminal states under [slug] (e.g. "connect_default").
Future<void> _connectAndShoot(
  IntegrationTestWidgetsFlutterBinding binding,
  WidgetTester tester,
  String prefix,
  String slug,
) async {
  // The servers/routing/network pages open a soft keyboard (search field);
  // it lingers on the dashboard and overflows every connect screenshot.
  await hideKeyboard(tester);
  if (_connectBtn().evaluate().isEmpty) {
    throw StateError('no Connect button on screen');
  }
  await tester.tap(_connectBtn());
  await settle(tester, seconds: 1);
  await shot(binding, tester, '${prefix}_dashboard__${slug}_connecting');

  await settle(tester, seconds: 2);
  if (find.byType(AcceptVpnPrivacyPolicyPage).evaluate().isNotEmpty) {
    final acceptBtn = find.widgetWithText(ElevatedButton, 'Accept');
    if (acceptBtn.evaluate().isNotEmpty) {
      await tester.tap(acceptBtn);
      await settle(tester, seconds: 4);
    }
    if (_connectBtn().evaluate().isNotEmpty) {
      await tester.tap(_connectBtn(), warnIfMissed: false);
      await settle(tester, seconds: 1);
    }
  }

  // Native VPN-permission dialog (outside the Flutter surface) — best-effort
  // accept via host-side key events, harmless if no dialog is up.
  await hostCmd(binding, tester, 'key_61'); // KEYCODE_TAB
  await hostCmd(binding, tester, 'key_66'); // KEYCODE_ENTER
  // The TAB/ENTER key events can land in the Flutter surface and refocus a
  // text field, popping the soft keyboard back up — hide it again so the
  // *_result screenshot isn't contaminated.
  await hideKeyboard(tester);

  await settle(tester, seconds: 10);
  await shot(binding, tester, '${prefix}_dashboard__${slug}_result');
}

/// Get the dashboard back to a disconnected state if we can.
Future<void> _disconnectIfNeeded(WidgetTester tester) async {
  await _dismissErrorDialog(tester);
  final disconnectBtn = find.widgetWithText(ElevatedButton, 'Disconnect');
  if (disconnectBtn.evaluate().isNotEmpty) {
    await tester.tap(disconnectBtn, warnIfMissed: false);
    await settle(tester, seconds: 5);
  }
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  // NOTE: flutter_test unmounts the whole widget tree after every testWidgets,
  // so login + connect variations live in ONE test to share the session.
  testWidgets('login flow + connect variations', (tester) async {
    requireE2eCredentials();

    // -------------------------------------------------------------------------
    // 1. Login with the persistent E2E account → dashboard
    // -------------------------------------------------------------------------
    await launchApp(tester);
    await waitForWelcome(tester); // cold start can exceed launchApp's settle
    await _backToWelcome(tester);
    await shot(binding, tester, '01_welcome__initial');

    bool home = await loginWithEmail(
      tester,
      email: kE2eEmail,
      password: kE2ePassword,
    );

    if (!home) {
      // Unknown account (first-ever run) — screenshot the rejection, then
      // bootstrap the persistent account with exactly these credentials.
      await shot(binding, tester, '02_login__account_missing_error');
      await _backToWelcome(tester);
      home = await registerNewAccount(
        tester,
        email: kE2eEmail,
        password: kE2ePassword,
      );
      debugPrint('LOGIN-FLOW: bootstrapped persistent account $kE2eEmail '
          '(registered: $home)');
    }

    expect(home, isTrue,
        reason: 'Neither login nor bootstrap-registration with $kE2eEmail '
            'reached the dashboard.');
    await hideKeyboard(tester);
    await settle(tester, seconds: 2);
    await shot(binding, tester, '03_dashboard__logged_in');

    // -------------------------------------------------------------------------
    // 2. Connect flow variations
    // -------------------------------------------------------------------------

    // --- (a) default server ---
    await captureState('10_dashboard__connect_default', () async {
      await _connectAndShoot(binding, tester, '10', 'connect_default');
    });
    await _disconnectIfNeeded(tester);

    // --- (b) change server, then connect ---
    await captureState('20_servers__alternative_selected', () async {
      await pushRoute(tester, AppRoutes.servers);
      await settle(tester, seconds: 4);
      // A free account can only select non-premium servers (premium ones
      // redirect to the paywall) — pick the first unselected free server.
      final altServer = find.byWidgetPredicate(
        (Widget w) =>
            w is ServerItem &&
            !w.isSelected &&
            !w.server.isPremium &&
            w.onPressed != null,
      );
      if (altServer.evaluate().isEmpty) {
        await popRoute(tester);
        throw StateError('no selectable non-premium alternative server');
      }
      await tester.tap(altServer.first);
      await settle(tester, seconds: 2);
      await shot(binding, tester, '20_servers__alternative_selected');
      await popRoute(tester);
    });
    await captureState('21_dashboard__connect_alt_server', () async {
      await _connectAndShoot(binding, tester, '21', 'connect_alt_server');
    });
    await _disconnectIfNeeded(tester);

    // --- (c) routing options, then connect ---
    await captureState('30_routing__options', () async {
      final routingRow = find.byType(RoutingButton);
      if (routingRow.evaluate().isEmpty) {
        throw StateError('no Routing row on dashboard');
      }
      await tester.tap(routingRow.first);
      await settle(tester, seconds: 3);
      await shot(binding, tester, '30_routing__options');
      // Toggle something if the page offers it (free tier usually just shows
      // an intro/empty state — the screenshot itself is the captured state).
      final toggle = find.byType(Switch);
      if (toggle.evaluate().isNotEmpty) {
        await tester.tap(toggle.first, warnIfMissed: false);
        await settle(tester, seconds: 2);
      }
      await _backToHome(tester);
    });
    if (onHomeScreen(tester)) {
      await captureState('31_dashboard__connect_after_routing', () async {
        await _connectAndShoot(binding, tester, '31', 'connect_after_routing');
      });
      await _disconnectIfNeeded(tester);
    }

    // --- (d) network options, then connect ---
    bool networkToggled = false;
    await captureState('40_network__options', () async {
      final networkRow = find.byType(NetworkButton);
      if (networkRow.evaluate().isEmpty) {
        throw StateError('no Network row on dashboard');
      }
      await tester.tap(networkRow.first);
      await settle(tester, seconds: 3);
      await shot(binding, tester, '40_network__options');
      final toggle = find.byType(CupertinoSwitch);
      if (toggle.evaluate().isNotEmpty) {
        await tester.tap(toggle.first, warnIfMissed: false);
        await settle(tester, seconds: 2);
        networkToggled = true;
        await shot(binding, tester, '41_network__option_toggled');
      }
      await popRoute(tester);
    });
    if (onHomeScreen(tester)) {
      await captureState('42_dashboard__connect_after_network_change', () async {
        await _connectAndShoot(
            binding, tester, '42', 'connect_after_network_change');
      });
      await _disconnectIfNeeded(tester);
    }
    // Restore the toggled network option so the persistent account's settings
    // stay stable between runs.
    if (networkToggled) {
      await captureState('43_network__option_restored', () async {
        await tester.tap(find.byType(NetworkButton).first);
        await settle(tester, seconds: 3);
        final toggle = find.byType(CupertinoSwitch);
        if (toggle.evaluate().isNotEmpty) {
          await tester.tap(toggle.first, warnIfMissed: false);
          await settle(tester, seconds: 2);
        }
        await popRoute(tester);
      });
    }

    logStateSummary();
  });
}
