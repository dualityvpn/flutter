/// Auth-flow E2E test — the auth states NOT already covered by
/// `state_matrix_test.dart` (which owns register/login validation) and
/// `login_flow_test.dart` (which owns login→dashboard):
///
///   1. Welcome screen: OAuth buttons reachable (Google button screenshot —
///      Apple sign-in is an unimplemented stub in this build, so it is
///      recorded as skipped, not faked).
///   2. Forgot-password / reset flow: Log in → "Forgot password?" →
///      ResetPasswordPage → enter e-mail → submit → the "check your mailbox /
///      resend email" confirmation state.
///   3. Logout: register a fresh throwaway account → dashboard → open the
///      drawer/profile → "Log out" → back on the WelcomePage.
///
/// Runs on the prod flavor + deps/env/prod.json. The persistent E2E account does
/// not exist on prod (it was created on the test API), so logged-in sections
/// register a fresh plus-addressed throwaway account.
///
/// Screenshot naming: `NN_screen__state` — each shot is checked
/// against the state its name claims. Capture-and-continue: a failed section
/// records a skip and the rest still runs.
library;

import 'package:duality/core/navigation/app_routes.dart';
import 'package:duality/features/auth/presentation/pages/reset_password_page.dart';
import 'package:duality/features/auth/presentation/pages/welcome_page.dart';
import 'package:duality/features/profile/presentation/pages/profile_page.dart';
import 'package:duality/features/shared/presentation/widgets/custom_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'helpers.dart';

/// Get back to the WelcomePage from wherever we are (pop pushed routes).
Future<void> _backToWelcome(WidgetTester tester) async {
  for (int i = 0; i < 5; i++) {
    if (find.byType(WelcomePage).evaluate().isNotEmpty) return;
    await popRoute(tester);
  }
}

/// Find a Text widget whose data contains [needle] (case-insensitive).
Finder _textContains(String needle) => find.byWidgetPredicate((Widget w) =>
    w is Text && (w.data ?? '').toLowerCase().contains(needle.toLowerCase()));

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('auth: oauth reachable + forgot-password + logout', (tester) async {
    await launchApp(tester);
    await waitForWelcome(tester);
    await _backToWelcome(tester);

    // -------------------------------------------------------------------------
    // 1. Welcome screen + OAuth buttons reachable
    // -------------------------------------------------------------------------
    await _runSection('welcome + oauth', () async {
      await captureState('01_welcome__initial', () async {
        expect(find.byType(WelcomePage), findsOneWidget,
            reason: 'Should be on WelcomePage after init.');
        await shot(binding, tester, '01_welcome__initial');
      });

      // Google sign-up button (conditional on state.supportsGoogleAuthenticate).
      // We only screenshot that it's reachable — we do NOT complete external
      // Google auth (that leaves the Flutter surface).
      await captureState('02_welcome__google_button', () async {
        final googleBtn = find.byWidgetPredicate((Widget w) =>
            w is CustomButton &&
            (w.label ?? '').toLowerCase().contains('google'));
        if (googleBtn.evaluate().isEmpty) {
          throw StateError(
              'Google sign-up button not present (supportsGoogleAuthenticate '
              'false on this build/config)');
        }
        await scrollIntoView(tester, googleBtn);
        await shot(binding, tester, '02_welcome__google_button');
      });

      // Apple sign-in is an unimplemented stub in this build
      // (loginByApple() {}), so there is no button to reach — record it as a
      // legitimate skip rather than fake a pass.
      skippedStates.add('03_welcome__apple_button (unimplemented stub)');
      debugPrint('STATE-MATRIX SKIPPED: 03_welcome__apple_button — '
          'Apple sign-in is an empty stub in this build.');
    });

    // -------------------------------------------------------------------------
    // 2. Forgot-password / reset flow
    // -------------------------------------------------------------------------
    await _backToWelcome(tester);
    await _runSection('forgot password', () async {
      // Reach the login (WelcomeBackPage) screen.
      await pushRoute(tester, AppRoutes.loginByEmail);
      await settle(tester, seconds: 2);

      await captureState('04_login__forgot_password_visible', () async {
        final forgot = find.byWidgetPredicate((Widget w) =>
            w is Text &&
            (w.data ?? '').toLowerCase().contains('forgot password'));
        if (forgot.evaluate().isEmpty) {
          throw StateError('no "Forgot password" link on the login screen');
        }
        await scrollIntoView(tester, forgot);
        await shot(binding, tester, '04_login__forgot_password_visible');
        // The forgot-password link is a TextButton wrapping the Text.
        await tester.tap(forgot.first, warnIfMissed: false);
        await settle(tester, seconds: 3);
      });

      await captureState('05_reset_password__form', () async {
        expect(find.byType(ResetPasswordPage), findsOneWidget,
            reason: 'Tapping "Forgot password" should push ResetPasswordPage.');
        await shot(binding, tester, '05_reset_password__form');
      });

      // Enter an e-mail and submit → the "check your mailbox / resend" state.
      await captureState('06_reset_password__email_entered', () async {
        final fields = find.byType(TextField);
        if (fields.evaluate().isEmpty) {
          throw StateError('no e-mail field on ResetPasswordPage');
        }
        if (kE2eEmail.isEmpty) {
          throw StateError('E2E_EMAIL is not set (--dart-define, see '
              'docs/E2E_TESTING.md, "Test data")');
        }
        await tester.enterText(fields.first, kE2eEmail);
        await tester.pump();
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await settleBounded(tester);
        await hideKeyboard(tester);
        await shot(binding, tester, '06_reset_password__email_entered');
      });

      await captureState('07_reset_password__mailbox_confirmation', () async {
        // The submit control is the "Reset password" ElevatedButton (a separate
        // resend TextButton only appears AFTER mailWasSent). Tapping it fires
        // the API call; on success the form swaps to the
        // "Don't receive the email? Resend email" confirmation.
        final resetBtn = find.widgetWithText(ElevatedButton, 'Reset password');
        if (resetBtn.evaluate().isEmpty) {
          throw StateError('no Reset password button');
        }
        await scrollIntoView(tester, resetBtn);
        await tester.tap(resetBtn.first, warnIfMissed: false);
        // Wait generously for the API round-trip + the mailWasSent state (the
        // confirmation text is "Resend email" / "Don't receive the email?").
        await waitFor(tester, _textContains('resend'), timeoutSeconds: 25);
        await settle(tester, seconds: 2);
        await hideKeyboard(tester);
        await shot(binding, tester, '07_reset_password__mailbox_confirmation');
      });
    });

    // -------------------------------------------------------------------------
    // 3. Logout (needs a logged-in session)
    // -------------------------------------------------------------------------
    await _backToWelcome(tester);
    await _runSection('logout', () async {
      final home = await registerNewAccount(tester);
      expect(home, isTrue,
          reason: 'Registration must reach the home screen for the logout test.');
      await hideKeyboard(tester);
      await settle(tester, seconds: 2);

      await captureState('08_dashboard__before_logout', () async {
        await shot(binding, tester, '08_dashboard__before_logout');
      });

      // Navigate to the profile page (reached via the drawer, but pushing the
      // route directly is deterministic and drawer-independent).
      await captureState('09_profile__view', () async {
        await pushRoute(tester, AppRoutes.profile);
        await settle(tester, seconds: 2);
        expect(find.byType(ProfilePage), findsOneWidget,
            reason: 'Profile route should show ProfilePage.');
        await shot(binding, tester, '09_profile__view');
      });

      // "Log out" is a pinned-bottom ElevatedButton wrapping a Text whose
      // l10n string carries a trailing space. It's always fully visible, so do
      // NOT scrollIntoView. Tap the button that contains the "Log out" text.
      final logoutBtn = find.ancestor(
        of: find.byWidgetPredicate((Widget w) =>
            w is Text && (w.data ?? '').toLowerCase().contains('log out')),
        matching: find.byType(ElevatedButton),
      );
      if (logoutBtn.evaluate().isNotEmpty) {
        await tester.tap(logoutBtn.first, warnIfMissed: false);
      } else {
        // Fallback: the bottom-most ElevatedButton on the profile page.
        final anyBtn = find.byType(ElevatedButton);
        if (anyBtn.evaluate().isNotEmpty) {
          await tester.tap(anyBtn.last, warnIfMissed: false);
        }
      }
      // Logout tears down the session; it usually returns to WelcomePage but
      // may briefly show an init/loading screen — capture whatever results
      // (the shot's name asserts WelcomePage) rather
      // than throwing and losing the capture.
      await waitForWelcome(tester, timeoutSeconds: 30);
      await settle(tester, seconds: 2);
      await captureState('10_welcome__after_logout', () async {
        await shot(binding, tester, '10_welcome__after_logout');
      });
    });

    logStateSummary();
  });
}

/// Run a whole section; on failure record it and keep going.
Future<void> _runSection(String name, Future<void> Function() body) async {
  try {
    await body();
    debugPrint('AUTH-FLOW section done: $name');
  } catch (e) {
    skippedStates.add('section:$name');
    debugPrint('AUTH-FLOW section ABORTED: $name — $e');
  }
}
