/// Shared helpers for the E2E integration tests (`app_test.dart` and
/// `state_matrix_test.dart`).
///
/// Screenshot naming convention: `NN_screen__state[__locale]` — the slug after
/// the ordinal describes the state the app is EXPECTED to be in; a screenshot
/// that shows a different state is a finding.
library;

import 'package:duality/core/navigation/app_routes.dart';
import 'package:duality/features/application/presentation/app.dart';
import 'package:duality/features/application/presentation/bloc/app_bloc.dart';
import 'package:duality/features/auth/presentation/pages/welcome_page.dart';
import 'package:duality/features/dashboard/presentation/pages/dashboard_page.dart';
import 'package:duality/features/service_plan/presentation/pages/service_plan_page.dart';
import 'package:duality/features/shared/presentation/widgets/custom_button.dart';
import 'package:duality/features/shared/presentation/widgets/error_alert_dialog.dart';
import 'package:duality/main.dart' as app;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:integration_test/integration_test.dart';

bool _appLaunched = false;

/// Persistent E2E account used by `login_flow_test.dart`. The credentials are
/// not in the source: pass `--dart-define=E2E_EMAIL=...` and
/// `--dart-define=E2E_PASSWORD=...` (docs/E2E_TESTING.md, "Test data"). If the
/// account doesn't exist yet the login test registers it with exactly these
/// credentials.
const String kE2eEmail = String.fromEnvironment('E2E_EMAIL');
const String kE2ePassword = String.fromEnvironment('E2E_PASSWORD');

/// Fail the test when the persistent account's credentials were not passed.
void requireE2eCredentials() {
  if (kE2eEmail.isEmpty || kE2ePassword.isEmpty) {
    fail('E2E_EMAIL / E2E_PASSWORD are not set. Pass them with --dart-define '
        '(docs/E2E_TESTING.md, "Test data").');
  }
}

// ---------------------------------------------------------------------------
// Capture-and-continue bookkeeping (shared by state_matrix_test.dart and
// login_flow_test.dart): one broken state must not take the rest with it.
// ---------------------------------------------------------------------------
final List<String> capturedStates = [];
final List<String> skippedStates = [];

/// Run [body]; on failure record the state as skipped instead of failing the
/// whole test.
Future<void> captureState(String label, Future<void> Function() body) async {
  try {
    await body();
    capturedStates.add(label);
    debugPrint('STATE-MATRIX captured: $label');
  } catch (e) {
    skippedStates.add(label);
    debugPrint('STATE-MATRIX SKIPPED: $label — $e');
  }
}

void logStateSummary() {
  debugPrint('STATE-MATRIX SUMMARY — captured ${capturedStates.length}, '
      'skipped ${skippedStates.length}');
  for (final c in capturedStates) {
    debugPrint('  captured: $c');
  }
  for (final s in skippedStates) {
    debugPrint('  skipped:  $s');
  }
}

/// Take a screenshot named [name] (see naming convention in the library docs).
///
/// Implementation note: this deliberately does NOT use `binding.takeScreenshot`.
/// On Android that requires `convertFlutterSurfaceToImage()`, which deadlocks
/// the test isolate on current emulator images (observed on API 36, software
/// and host-GPU renderers alike, Impeller on OR off) — and screenshots would
/// only reach the driver after the whole run finished anyway. Instead we print
/// an `E2E-SHOT:` marker; a host-side process that tails the drive's stdout
/// can capture the real screen with `adb exec-out screencap`, which also makes
/// native dialogs (VPN permission prompt) visible (docs/E2E_TESTING.md).
Future<void> shot(
  IntegrationTestWidgetsFlutterBinding binding,
  WidgetTester tester,
  String name,
) async {
  debugPrint('E2E-SHOT:$name');
  // Hold the frame while the host runs screencap.
  await settle(tester, seconds: 2);
}

/// Close the REAL soft keyboard. `tester.testTextInput.receiveAction` only
/// talks to the mock input channel — the on-screen IME stays up and squeezes
/// every subsequent screenshot (and causes bogus overflows).
Future<void> hideKeyboard(WidgetTester tester) async {
  FocusManager.instance.primaryFocus?.unfocus();
  await SystemChannels.textInput.invokeMethod<void>('TextInput.hide');
  await settle(tester, seconds: 1);
}

/// Pump frames for [seconds] of wall-clock time. Unlike `pumpAndSettle` this
/// never times out on perpetual animations (spinners, pulsing buttons).
Future<void> settle(WidgetTester tester, {int seconds = 8}) async {
  final end = DateTime.now().add(Duration(seconds: seconds));
  while (DateTime.now().isBefore(end)) {
    await tester.pump(const Duration(milliseconds: 200));
  }
}

/// Pump until [finder] matches or [timeoutSeconds] elapse. Returns whether it
/// matched. Cold starts on a freshly-cleared app can take well over 10s
/// (DI init + remote config fetch), so entry points should wait, not assume.
Future<bool> waitFor(
  WidgetTester tester,
  Finder finder, {
  int timeoutSeconds = 60,
}) async {
  final end = DateTime.now().add(Duration(seconds: timeoutSeconds));
  while (DateTime.now().isBefore(end)) {
    await tester.pump(const Duration(milliseconds: 200));
    if (finder.evaluate().isNotEmpty) return true;
  }
  return finder.evaluate().isNotEmpty;
}

/// Wait for the logged-out WelcomePage to appear.
Future<bool> waitForWelcome(WidgetTester tester, {int timeoutSeconds = 60}) =>
    waitFor(tester, find.byType(WelcomePage), timeoutSeconds: timeoutSeconds);

/// `pumpAndSettle` with a hard upper bound. On screens with perpetual
/// animations (the pulsing connect screen!) a raw `pumpAndSettle()` blocks
/// until its default 10-minute timeout and then throws — this returns after at
/// most [seconds] and swallows the timeout error.
Future<void> settleBounded(WidgetTester tester, {int seconds = 5}) async {
  try {
    await tester.pumpAndSettle(
      const Duration(milliseconds: 100),
      EnginePhase.sendSemanticsUpdate,
      Duration(seconds: seconds),
    );
  } catch (_) {
    // 'pumpAndSettle timed out' — animations still running; that's fine.
  }
}

/// Drag-scroll until [target] is in the viewport (or give up after [maxScrolls]).
/// `scrollUntilVisible` requires a Scrollable finder that resolves to exactly
/// one element, and the welcome/registration pages use Slivers which can have
/// quirks — so we do it manually.
Future<bool> scrollIntoView(
  WidgetTester tester,
  Finder target, {
  int maxScrolls = 8,
  double dy = -150,
}) async {
  for (int i = 0; i < maxScrolls; i++) {
    if (target.evaluate().isNotEmpty) {
      // present in the tree, but might still be off-screen — let dragUntilVisible verify
      final scrollable = find.byType(Scrollable);
      if (scrollable.evaluate().isNotEmpty) {
        try {
          await tester.dragUntilVisible(target, scrollable.first, Offset(0, dy));
          return true;
        } catch (_) {
          // fall through to manual swipe
        }
      }
    }
    // If there's no Scrollable to drag (target sits in a Column / pinned
    // bottom bar, or the whole page fits), don't blow up on
    // `Scrollable.first` — the target is either already present (return true)
    // or genuinely absent (give up). Callers that tap after this treat a
    // present-but-unscrolled target as visible.
    final scrollable = find.byType(Scrollable);
    if (scrollable.evaluate().isEmpty) {
      return target.evaluate().isNotEmpty;
    }
    await tester.drag(scrollable.first, Offset(0, dy));
    await settleBounded(tester);
    if (target.evaluate().isNotEmpty) return true;
  }
  return target.evaluate().isNotEmpty;
}

/// Start the real app exactly once per test process. Subsequent calls (from
/// later `testWidgets` in the same file) just pump the existing tree — calling
/// `app.main()` twice would re-run DI configuration and crash GetIt.
Future<void> launchApp(WidgetTester tester, {int settleSeconds = 10}) async {
  if (_appLaunched) {
    await settle(tester, seconds: 1);
    return;
  }
  _appLaunched = true;
  // Tolerate layout overflows at drive level: they're real findings, but the
  // striped bars are visible on the screenshots — they
  // must not mark the whole drive red and mask the state capture results.
  final FlutterExceptionHandler? original = FlutterError.onError;
  FlutterError.onError = (FlutterErrorDetails details) {
    if (details.exceptionAsString().contains('overflowed by')) {
      debugPrint(
          'E2E tolerated overflow: ${details.exceptionAsString().split('\n').first}');
      return;
    }
    original?.call(details);
  };
  app.main();
  await settle(tester, seconds: settleSeconds);
  // Release the app's accessibility-semantics handle: flutter_test fails any
  // test that ends with a live SemanticsHandle, and this harness drives
  // widgets directly (semantics not needed).
  app.semanticsHandle?.dispose();
  app.semanticsHandle = null;
}

/// A BuildContext that lives under the router/MaterialApp.
BuildContext appContext(WidgetTester tester) =>
    tester.element(find.byType(Navigator).last);

GoRouter router(WidgetTester tester) => GoRouter.of(appContext(tester));

/// Switch the in-app locale via [AppBloc] (the app persists it, so tests must
/// restore `en` when done).
Future<void> setLocale(WidgetTester tester, String languageCode) async {
  final BuildContext ctx = tester.element(find.byType(App));
  ctx.read<AppBloc>().add(AppEvent.changeLocale(Locale(languageCode)));
  await settle(tester, seconds: 2);
}

/// Ask the HOST (a process tailing the drive's stdout) to run an adb command the
/// device itself has no permission for: `airplane_on`, `airplane_off`, or
/// `key_<keycode>` (input keyevent, e.g. into native dialogs). Fire-and-wait:
/// the host executes within the settle window.
Future<void> hostCmd(
  IntegrationTestWidgetsFlutterBinding binding,
  WidgetTester tester,
  String cmd,
) async {
  debugPrint('E2E-CMD:$cmd');
  await settle(tester, seconds: 2);
}

bool onHomeScreen(WidgetTester tester) =>
    find.byType(ServicePlanPage).evaluate().isNotEmpty ||
    find.byType(DashboardPage).evaluate().isNotEmpty;

/// Walk whatever interstitials come after signup/login (Adapty paywall, etc.)
/// until the home screen shows. English button labels only — keep the locale
/// `en` while calling this.
Future<bool> walkToHome(WidgetTester tester, {int maxSteps = 6}) async {
  for (int step = 0; step < maxSteps; step++) {
    await settle(tester, seconds: 4);
    if (onHomeScreen(tester)) return true;

    for (final keyword in const [
      'continue', 'next', 'get started', 'allow', 'ok', 'skip',
    ]) {
      final btn = find.byWidgetPredicate((Widget w) {
        if (w is Text) {
          return (w.data ?? '').toLowerCase().contains(keyword);
        }
        return false;
      });
      if (btn.evaluate().isNotEmpty) {
        try {
          await tester.tap(btn.first, warnIfMissed: false);
          // NEVER a raw pumpAndSettle here: interstitials can land on the
          // animated connect screen, which pumpAndSettle waits 10min on.
          await settleBounded(tester);
          break;
        } catch (_) {
          // ignore, try next keyword
        }
      }
    }
  }
  return onHomeScreen(tester);
}

/// Register an account and walk to the home screen (ServicePlanPage /
/// DashboardPage). Mirrors the flow proven green in `app_test.dart`, minus the
/// screenshots and asserts. Assumes the app is on the WelcomePage and the
/// locale is `en`. Pass [email]/[password] for a fixed account (login-flow
/// test); defaults to a unique throwaway account.
///
/// Returns true when home was reached.
Future<bool> registerNewAccount(
  WidgetTester tester, {
  String? email,
  String? password,
}) async {
  // ----- Welcome page: "Sign up with E-mail" -----
  // Match "Sign up with E-mail" — the hyphen in "E-mail" means we look for
  // "mail" not "email".
  final emailSignupBtn = find.byWidgetPredicate(
    (Widget w) =>
        w is CustomButton && (w.label ?? '').toLowerCase().contains('mail'),
  );
  if (emailSignupBtn.evaluate().isEmpty) return false;
  await tester.tap(emailSignupBtn);
  await settle(tester, seconds: 3);

  // ----- Registration form -----
  final stamp = DateTime.now().millisecondsSinceEpoch;
  email ??= 'duality.uitest+$stamp@example.com';
  password ??= 'Test1234!';

  final textFields = find.byType(TextField);
  if (textFields.evaluate().length < 3) return false;
  await tester.enterText(textFields.at(0), email);
  await tester.pump();
  await tester.enterText(textFields.at(1), password);
  await tester.pump();
  await tester.enterText(textFields.at(2), password);
  await settleBounded(tester);
  await tester.testTextInput.receiveAction(TextInputAction.done);
  await settleBounded(tester);
  await hideKeyboard(tester);

  final checkboxes = find.byType(Checkbox);
  for (int i = 0; i < checkboxes.evaluate().length; i++) {
    await scrollIntoView(tester, checkboxes.at(i));
    await tester.tap(checkboxes.at(i), warnIfMissed: false);
    await settleBounded(tester);
  }

  final signUpFinder = find.widgetWithText(ElevatedButton, 'Sign up');
  await scrollIntoView(tester, signUpFinder);
  if (signUpFinder.evaluate().isEmpty) return false;
  await tester.tap(signUpFinder);
  await settle(tester, seconds: 6);

  return walkToHome(tester);
}

/// Log in with [email]/[password] from the WelcomePage. Returns true when the
/// home screen was reached; false when login failed (error dialog and login
/// screen still up — callers can screenshot and fall back to registration).
Future<bool> loginWithEmail(
  WidgetTester tester, {
  required String email,
  required String password,
}) async {
  router(tester).pushNamed(AppRoutes.loginByEmail.name);
  await settle(tester, seconds: 3);

  final fields = find.byType(TextField);
  if (fields.evaluate().length < 2) return false;
  await tester.enterText(fields.at(0), email);
  await tester.pump();
  await tester.enterText(fields.at(1), password);
  await tester.pump();
  await tester.testTextInput.receiveAction(TextInputAction.done);
  await settleBounded(tester);
  await hideKeyboard(tester);

  final loginBtn = find.widgetWithText(ElevatedButton, 'Log in');
  if (loginBtn.evaluate().isEmpty) return false;
  // The login screen overflows by ~62px on small devices (app bug DUAL-login-
  // overflow): the button's center can be clipped and the tap silently lands
  // on the "or" divider — scroll it fully into view first.
  await scrollIntoView(tester, loginBtn);
  await tester.tap(loginBtn, warnIfMissed: false);
  // A successful login can take well over 10s on the emulator (API + profile
  // + config fetch) — poll generously before declaring failure.
  for (int i = 0; i < 15; i++) {
    await settle(tester, seconds: 2);
    if (onHomeScreen(tester)) return true;
    // Login rejected? Leave the error dialog up for the caller to screenshot.
    if (find.byType(ErrorAlertDialog).evaluate().isNotEmpty) return false;
  }
  return walkToHome(tester, maxSteps: 3);
}

/// Push a named route from wherever we currently are.
Future<void> pushRoute(WidgetTester tester, AppRoutes route) async {
  router(tester).pushNamed(route.name);
  await settle(tester, seconds: 3);
}

/// Pop the top route if possible.
Future<void> popRoute(WidgetTester tester) async {
  final r = router(tester);
  if (r.canPop()) r.pop();
  await settle(tester, seconds: 2);
}
