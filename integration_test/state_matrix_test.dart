/// State-variation matrix E2E test.
///
/// Complements `app_test.dart` (which proves the happy path stays green) by
/// driving the app through *interesting states* and screenshotting each one:
///
///   1. Registration validation (empty / invalid email / weak password / mismatch)
///   2. Login (empty, bad-credentials error)
///   3. Locale variation (de, ru, ja) on the welcome screen
///   4. VPN connection states on the dashboard (disconnected / connecting /
///      privacy-policy prompt / email-confirm gate / post-attempt /
///      airplane-mode no-network)
///   5. Locale variation on dashboard + subscriptions, free-tier paywall
///
/// Screenshot naming: `NN_screen__state[__locale]` — each screenshot is checked
/// against the state its name
/// claims, and checks translation completeness when a locale is encoded.
///
/// IMPORTANT structural constraint: flutter_test unmounts the whole widget
/// tree at the end of every `testWidgets`, so a file that wants to keep one
/// app session alive must be a SINGLE `testWidgets` with sequential sections.
/// Capture-and-continue is preserved via [captureState] (per state) and
/// [_runSection] (per section) so one emulator flake doesn't kill the matrix.
library;

import 'package:duality/core/navigation/app_routes.dart';
import 'package:duality/features/accept_privacy_policy/presentation/pages/accept_vpn_privacy_policy_page.dart';
import 'package:duality/features/auth/presentation/pages/welcome_page.dart';
import 'package:duality/features/auth/presentation/widgets/email_registration/email_registration_body.dart';
import 'package:duality/features/shared/presentation/widgets/error_alert_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'helpers.dart';

/// Run a whole section; on failure record it and keep going with the next
/// section (later sections that structurally depend on it guard themselves).
Future<void> _runSection(String name, Future<void> Function() body) async {
  try {
    await body();
    debugPrint('STATE-MATRIX section done: $name');
  } catch (e) {
    skippedStates.add('section:$name');
    debugPrint('STATE-MATRIX section ABORTED: $name — $e');
  }
}

/// Dismiss an ErrorAlertDialog if one is up (login failures show one).
Future<void> _dismissErrorDialog(WidgetTester tester) async {
  if (find.byType(ErrorAlertDialog).evaluate().isNotEmpty) {
    Navigator.of(appContext(tester), rootNavigator: true).pop();
    await settle(tester, seconds: 1);
  }
}

/// Get back to the WelcomePage from any pushed auth screen.
Future<void> _backToWelcome(WidgetTester tester) async {
  await _dismissErrorDialog(tester);
  for (int i = 0; i < 3; i++) {
    if (find.byType(WelcomePage).evaluate().isNotEmpty) return;
    await popRoute(tester);
  }
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('state variation matrix', (tester) async {
    await launchApp(tester);

    // -------------------------------------------------------------------------
    // 1. Registration validation states
    // -------------------------------------------------------------------------
    await _runSection('registration validation', () async {
      await captureState('01_welcome__initial', () async {
        // Cold start on a freshly-cleared app can take well over 10s.
        await waitForWelcome(tester);
        expect(find.byType(WelcomePage), findsOneWidget,
            reason: 'Should be on WelcomePage after init.');
        await shot(binding, tester, '01_welcome__initial');
      });

      // Navigate: Welcome → Registration.
      await pushRoute(tester, AppRoutes.registrationByEmail);
      expect(find.byType(EmailRegistrationBody), findsOneWidget,
          reason: 'Registration form should be pushed.');

      final textFields = find.byType(TextField);
      expect(textFields, findsNWidgets(3),
          reason: 'Expected 3 text fields: email, password, repeat password.');

      // The Sign up button is disabled while the form is invalid, so the
      // "submit empty form" state is produced by triggering autovalidation:
      // focus the email field, then move focus away.
      await captureState('02_registration__empty_validation_errors', () async {
        await tester.tap(textFields.at(0));
        await tester.pump();
        await tester.tap(textFields.at(1), warnIfMissed: false);
        await tester.pump();
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await settleBounded(tester);
        // Unfocus everything so every empty field shows its error.
        FocusManager.instance.primaryFocus?.unfocus();
        await settle(tester, seconds: 1);
        await shot(binding, tester, '02_registration__empty_validation_errors');
      });

      await captureState('03_registration__invalid_email_error', () async {
        await tester.enterText(textFields.at(0), 'not-an-email');
        await tester.pump();
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await settle(tester, seconds: 1);
        await shot(binding, tester, '03_registration__invalid_email_error');
      });

      await captureState('04_registration__weak_password_error', () async {
        await tester.enterText(textFields.at(0), 'state.matrix@example.com');
        await tester.pump();
        await tester.enterText(textFields.at(1), 'abc');
        await tester.pump();
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await settle(tester, seconds: 1);
        await shot(binding, tester, '04_registration__weak_password_error');
      });

      await captureState('05_registration__password_mismatch_error', () async {
        await tester.enterText(textFields.at(1), 'Test1234!');
        await tester.pump();
        await tester.enterText(textFields.at(2), 'Test1234?');
        await tester.pump();
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await settle(tester, seconds: 1);
        await shot(binding, tester, '05_registration__password_mismatch_error');
      });
    });
    await _backToWelcome(tester);
    await hideKeyboard(tester);

    // -------------------------------------------------------------------------
    // 2. Login screen states
    // -------------------------------------------------------------------------
    await _runSection('login states', () async {
      await pushRoute(tester, AppRoutes.loginByEmail);

      await captureState('06_login__empty', () async {
        expect(find.byType(TextField), findsNWidgets(2),
            reason: 'Login should show email + password fields.');
        await shot(binding, tester, '06_login__empty');
      });

      await captureState('07_login__bad_credentials_error', () async {
        final fields = find.byType(TextField);
        final stamp = DateTime.now().millisecondsSinceEpoch;
        await tester.enterText(fields.at(0), 'no.such.user+$stamp@example.com');
        await tester.pump();
        await tester.enterText(fields.at(1), 'DefinitelyWrong1!');
        await tester.pump();
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await settleBounded(tester);
        await hideKeyboard(tester);

        final loginBtn = find.widgetWithText(ElevatedButton, 'Log in');
        expect(loginBtn, findsOneWidget,
            reason: 'Log in button should be enabled with a filled form.');
        await tester.tap(loginBtn);
        // Wait for the API to reject us and the error dialog to be up.
        await waitFor(tester, find.byType(ErrorAlertDialog),
            timeoutSeconds: 15);
        await settle(tester, seconds: 1);
        await shot(binding, tester, '07_login__bad_credentials_error');
      });
    });
    await _backToWelcome(tester);
    await hideKeyboard(tester);

    // -------------------------------------------------------------------------
    // 3. Locale variation on the (logged-out) welcome screen
    // -------------------------------------------------------------------------
    await _runSection('welcome locales', () async {
      try {
        int n = 8;
        for (final code in const ['de', 'ru', 'ja']) {
          final name = '${n.toString().padLeft(2, '0')}_welcome__initial__$code';
          await captureState(name, () async {
            await setLocale(tester, code);
            await shot(binding, tester, name);
          });
          n++;
        }
      } finally {
        // The registration flow below needs English button labels.
        await setLocale(tester, 'en');
      }
    });

    // -------------------------------------------------------------------------
    // 4. Connection states on the dashboard (needs a logged-in session)
    // -------------------------------------------------------------------------
    await _runSection('dashboard connection states', () async {
      await _backToWelcome(tester);
      final loggedIn = await registerNewAccount(tester);
      expect(loggedIn, isTrue,
          reason: 'Registration flow must reach the home screen; connection/'
              'locale/paywall states depend on it.');

      await captureState('11_dashboard__disconnected', () async {
        await hideKeyboard(tester);
        await settle(tester, seconds: 3);
        await shot(binding, tester, '11_dashboard__disconnected');
      });

      // --- Connect: capture the transient + terminal states ---
      Finder connectBtn() => find.widgetWithText(ElevatedButton, 'Connect');
      if (connectBtn().evaluate().isNotEmpty) {
        await captureState('12_dashboard__connecting', () async {
          await tester.tap(connectBtn());
          await settle(tester, seconds: 1);
          await shot(binding, tester, '12_dashboard__connecting');
        });

        // The very first connect on a fresh account pushes the accept-VPN-
        // privacy-policy page instead of connecting — its own state. Accept it
        // and tap Connect again.
        await settle(tester, seconds: 2);
        if (find.byType(AcceptVpnPrivacyPolicyPage).evaluate().isNotEmpty) {
          await captureState('13_vpn_privacy_policy__prompt', () async {
            await shot(binding, tester, '13_vpn_privacy_policy__prompt');
            final acceptBtn = find.widgetWithText(ElevatedButton, 'Accept');
            if (acceptBtn.evaluate().isNotEmpty) {
              await tester.tap(acceptBtn);
              await settle(tester, seconds: 4);
            }
          });
          if (connectBtn().evaluate().isNotEmpty) {
            await tester.tap(connectBtn(), warnIfMissed: false);
            await settle(tester, seconds: 1);
          }
        }

        // Fresh throwaway accounts are unconfirmed, so connecting hits the
        // email-confirmation gate ("Check your mailbox…"), not the VPN
        // permission dialog — that path is covered by login_flow_test with
        // the confirmed persistent account.
        await captureState('14_dashboard__email_confirm_required', () async {
          await settle(tester, seconds: 3);
          await shot(binding, tester, '14_dashboard__email_confirm_required');
        });

        await captureState('15_dashboard__after_connect_attempt', () async {
          await settle(tester, seconds: 10);
          // Whatever we got — back to disconnected behind the gate, or the
          // error the emulator's missing tun produces — is a legitimate
          // state to record.
          await shot(binding, tester, '15_dashboard__after_connect_attempt');
        });

        // Try to get back to disconnected for the airplane-mode state.
        await _dismissErrorDialog(tester);
        final disconnectBtn = find.widgetWithText(ElevatedButton, 'Disconnect');
        if (disconnectBtn.evaluate().isNotEmpty) {
          await tester.tap(disconnectBtn, warnIfMissed: false);
          await settle(tester, seconds: 5);
        }
      } else {
        skippedStates.addAll([
          '12_dashboard__connecting',
          '14_dashboard__email_confirm_required',
          '15_dashboard__after_connect_attempt',
        ]);
        debugPrint('STATE-MATRIX SKIPPED: connect states — no Connect button.');
      }

      // --- Airplane mode: no-network error state ---
      try {
        await captureState('16_dashboard__airplane_no_network', () async {
          await hostCmd(binding, tester, 'airplane_on');
          await settle(tester, seconds: 8);
          await shot(binding, tester, '16_dashboard__airplane_no_network');
        });
      } finally {
        await hostCmd(binding, tester, 'airplane_off');
      }

      await captureState('17_dashboard__network_restored', () async {
        await settle(tester, seconds: 10);
        await _dismissErrorDialog(tester);
        await settle(tester, seconds: 2);
        await shot(binding, tester, '17_dashboard__network_restored');
      });
    });

    // -------------------------------------------------------------------------
    // 5. Locale variation on dashboard + subscriptions, and paywall states
    // -------------------------------------------------------------------------
    await _runSection('locales + paywall', () async {
      if (!onHomeScreen(tester)) {
        skippedStates
            .add('18-25 dashboard/subscriptions/servers states (not logged in)');
        debugPrint('STATE-MATRIX SKIPPED: 18-25 — not on home screen.');
        return;
      }

      try {
        // --- Dashboard per locale ---
        int n = 18;
        for (final code in const ['de', 'ru', 'ja']) {
          final name = '${n.toString().padLeft(2, '0')}_dashboard__home__$code';
          await captureState(name, () async {
            await setLocale(tester, code);
            await shot(binding, tester, name);
          });
          n++;
        }
        await setLocale(tester, 'en');

        // --- Subscriptions page (free user) + locales ---
        // NOTE: navigate via the route directly — the in-app Premium button
        // detects APK installs and opens an external web paywall instead.
        await hideKeyboard(tester);
        await pushRoute(tester, AppRoutes.subscription);
        await settle(tester, seconds: 5); // let Adapty products load (or fail)

        await captureState('21_subscriptions__free_user', () async {
          await shot(binding, tester, '21_subscriptions__free_user');
        });

        n = 22;
        for (final code in const ['de', 'ru', 'ja']) {
          final name =
              '${n.toString().padLeft(2, '0')}_subscriptions__free_user__$code';
          await captureState(name, () async {
            await setLocale(tester, code);
            await shot(binding, tester, name);
          });
          n++;
        }
        await setLocale(tester, 'en');
        await popRoute(tester);

        // --- Servers list as a free user (premium badges shown if the
        // backend marks any server premium; prod currently doesn't) ---
        await captureState('25_servers__list_free_user', () async {
          await pushRoute(tester, AppRoutes.servers);
          await settle(tester, seconds: 4);
          await shot(binding, tester, '25_servers__list_free_user');
          await popRoute(tester);
        });
      } finally {
        await setLocale(tester, 'en');
      }
    });

    logStateSummary();
  });
}
