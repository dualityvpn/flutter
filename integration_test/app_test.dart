import 'package:duality/features/auth/presentation/pages/welcome_page.dart';
import 'package:duality/features/auth/presentation/widgets/email_registration/email_registration_body.dart';
import 'package:duality/features/dashboard/presentation/pages/dashboard_page.dart';
import 'package:duality/features/service_plan/presentation/pages/service_plan_page.dart';
import 'package:duality/features/shared/presentation/widgets/custom_button.dart';
import 'package:duality/main.dart' as app;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

// Shared _shot/_settle/_scrollIntoView helpers live in helpers.dart so
// state_matrix_test.dart can reuse them; the flow below is unchanged.
import 'helpers.dart';

Future<void> _shot(
  IntegrationTestWidgetsFlutterBinding binding,
  WidgetTester tester,
  String name,
) =>
    shot(binding, tester, name);

Future<void> _settle(WidgetTester tester, {int seconds = 8}) =>
    settle(tester, seconds: seconds);

Future<bool> _scrollIntoView(
  WidgetTester tester,
  Finder target, {
  int maxScrolls = 8,
  double dy = -150,
}) =>
    scrollIntoView(tester, target, maxScrolls: maxScrolls, dy: dy);

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('welcome → registration → sign up → home', (tester) async {
    app.main();
    await _settle(tester, seconds: 10);
    // Release the app's semantics handle — a live one fails the end-of-test
    // verification (this harness drives widgets directly, no semantics needed).
    app.semanticsHandle?.dispose();
    app.semanticsHandle = null;
    await _shot(binding, tester, '01_after_launch');

    // ----- Welcome page -----
    // Cold start on a freshly-cleared app (`pm clear` before the run) can
    // take well over 10s — poll instead of asserting immediately.
    await waitForWelcome(tester);
    expect(find.byType(WelcomePage), findsOneWidget,
        reason: 'Should be on WelcomePage after init.');

    // Match "Sign up with E-mail" — the hyphen in "E-mail" means we look for
    // "mail" not "email".
    final emailSignupBtn = find.byWidgetPredicate(
      (Widget w) =>
          w is CustomButton && (w.label ?? '').toLowerCase().contains('mail'),
    );
    expect(emailSignupBtn, findsOneWidget,
        reason: 'Sign-up-with-email button must be visible on the welcome screen.');
    await _shot(binding, tester, '02_welcome_ready');

    await tester.tap(emailSignupBtn);
    await _settle(tester, seconds: 3);
    await _shot(binding, tester, '03_registration_landed');

    // ----- Registration page -----
    expect(find.byType(EmailRegistrationBody), findsOneWidget);

    // Each unique run gets its own email so we don't collide with prior accounts.
    final stamp = DateTime.now().millisecondsSinceEpoch;
    final email = 'duality.uitest+$stamp@example.com';
    const password = 'Test1234!';

    final textFields = find.byType(TextField);
    expect(textFields, findsNWidgets(3),
        reason: 'Expected 3 text fields: email, password, repeat password.');

    await tester.enterText(textFields.at(0), email);
    await tester.pump();
    await tester.enterText(textFields.at(1), password);
    await tester.pump();
    await tester.enterText(textFields.at(2), password);
    await settleBounded(tester);
    // Dismiss the soft keyboard so it doesn't cover later widgets.
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await settleBounded(tester);
    await _shot(binding, tester, '04_form_filled');

    // ----- Accept all three policy checkboxes -----
    final checkboxes = find.byType(Checkbox);
    expect(checkboxes, findsNWidgets(3),
        reason: 'Expected 3 checkboxes: Terms, Privacy, Bandwidth.');
    for (int i = 0; i < 3; i++) {
      // Each checkbox might be off-screen on small devices — scroll it in.
      await _scrollIntoView(tester, checkboxes.at(i));
      await tester.tap(checkboxes.at(i), warnIfMissed: false);
      await settleBounded(tester);
    }
    await _shot(binding, tester, '05_form_agreed');

    // ----- Submit sign up -----
    // The Sign Up button is the bottom ElevatedButton with text "Sign up".
    final signUpFinder = find.widgetWithText(ElevatedButton, 'Sign up');
    await _scrollIntoView(tester, signUpFinder);
    expect(signUpFinder, findsOneWidget);
    await _shot(binding, tester, '06_signup_button_visible');

    await tester.tap(signUpFinder);
    await _settle(tester, seconds: 6);
    await _shot(binding, tester, '07_after_signup_tap');

    // ----- Walk whatever comes between signup and the home screen -----
    // Possible post-signup screens: Adapty paywall, accept VPN privacy, etc.
    // For APK installs (which is what `adb install` simulates) the app skips
    // DashboardPage (first-time intro) and lands on ServicePlanPage (home /
    // VPN Connect screen). We accept either as a successful landing.
    bool reachedHome = false;
    for (int step = 0; step < 6; step++) {
      await _settle(tester, seconds: 4);
      await _shot(binding, tester, '${8 + step}_post_signup_step${step + 1}');

      if (find.byType(ServicePlanPage).evaluate().isNotEmpty ||
          find.byType(DashboardPage).evaluate().isNotEmpty) {
        reachedHome = true;
        break;
      }

      // Try a few common forward-navigation gestures, swallowing failures.
      for (final keyword in const ['continue', 'next', 'get started', 'allow', 'ok', 'skip']) {
        final btn = find.byWidgetPredicate((Widget w) {
          if (w is Text) {
            return (w.data ?? '').toLowerCase().contains(keyword);
          }
          return false;
        });
        if (btn.evaluate().isNotEmpty) {
          try {
            await tester.tap(btn.first, warnIfMissed: false);
            // Bounded settle — a raw pumpAndSettle() here hung a full run for
            // 10 minutes when a tap landed on the animated connect screen
            // (perpetual pulse animation never settles).
            await settleBounded(tester);
            break;
          } catch (_) {
            // ignore, try next keyword
          }
        }
      }
    }

    await _shot(binding, tester, '50_home_reached');

    expect(reachedHome, isTrue,
        reason: 'After signup we expected to land on ServicePlanPage (home / '
            'Connect screen) or DashboardPage (first-time intro) within ~30s. '
            'Inspect 07_*..50_home_reached.png to see where we actually ended up.');

    // ----- Tap Connect and see if the VPN engages -----
    // On the very first VPN start Android pops a system permission dialog —
    // that's outside Flutter's widget tree, so it shows up as a black/empty
    // overlay in our screenshot. Detect it via the post-tap screenshots.
    final connectBtn = find.widgetWithText(ElevatedButton, 'Connect');
    if (connectBtn.evaluate().isNotEmpty) {
      await tester.tap(connectBtn);
      await _settle(tester, seconds: 2);
      await _shot(binding, tester, '51_after_connect_tap');

      // Wait through any permission dialog + connecting state.
      for (int step = 0; step < 5; step++) {
        await _settle(tester, seconds: 3);
        await _shot(binding, tester, '${52 + step}_connect_step${step + 1}');
      }
    } else {
      // ignore: avoid_print
      print('NOTE: No "Connect" button found on the home screen — '
          'maybe the locale changed the label or we landed on a paywall.');
    }

    await _shot(binding, tester, '99_final');
  });
}
