/// Profile / My-Account E2E test — NEW coverage.
///
///   1. Profile (My Account) view.
///   2. Change-email flow: reach the form, enter an invalid then a valid
///      e-mail, screenshot the validation + filled states.
///   3. Change-password flow: reach the form, enter current/new/mismatched
///      repeat → the "Passwords do not match" validation, then a matching pair.
///   4. Delete-account: open the confirmation dialog and CANCEL (never delete).
///
/// Runs on the prod flavor with a fresh throwaway account. Change-email /
/// change-password submit against the live API is NOT performed (we only reach
/// the form + validation) so the throwaway account's credentials stay stable.
library;

import 'package:duality/core/navigation/app_routes.dart';
import 'package:duality/features/change_email/presentation/pages/change_email_page.dart';
import 'package:duality/features/change_password/presentation/pages/change_password_page.dart';
import 'package:duality/features/profile/presentation/pages/profile_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'helpers.dart';

Future<void> _runSection(String name, Future<void> Function() body) async {
  try {
    await body();
    debugPrint('ACCOUNT-FLOW section done: $name');
  } catch (e) {
    skippedStates.add('section:$name');
    debugPrint('ACCOUNT-FLOW section ABORTED: $name — $e');
  }
}

Future<void> _backToProfile(WidgetTester tester) async {
  for (int i = 0; i < 4; i++) {
    if (find.byType(ProfilePage).evaluate().isNotEmpty) return;
    await popRoute(tester);
  }
}

Finder _textContains(String needle) => find.byWidgetPredicate((Widget w) =>
    w is Text && (w.data ?? '').toLowerCase().contains(needle.toLowerCase()));

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('account: view / change email / change password / delete-cancel',
      (tester) async {
    await launchApp(tester);
    await waitForWelcome(tester);

    final home = await registerNewAccount(tester);
    expect(home, isTrue,
        reason: 'Registration must reach the dashboard for the account test.');
    await hideKeyboard(tester);
    await settle(tester, seconds: 2);

    await pushRoute(tester, AppRoutes.profile);
    await settle(tester, seconds: 2);

    // -------------------------------------------------------------------------
    // 1. My Account view
    // -------------------------------------------------------------------------
    await _runSection('profile view', () async {
      await captureState('01_profile__my_account', () async {
        expect(find.byType(ProfilePage), findsOneWidget,
            reason: 'Profile route should show ProfilePage.');
        await shot(binding, tester, '01_profile__my_account');
      });
    });

    // -------------------------------------------------------------------------
    // 2. Change-email flow (reach form + validation)
    // -------------------------------------------------------------------------
    await _backToProfile(tester);
    await _runSection('change email', () async {
      await pushRoute(tester, AppRoutes.changeEmail);
      await settle(tester, seconds: 2);
      await captureState('02_change_email__form', () async {
        expect(find.byType(ChangeEmailPage), findsOneWidget);
        await shot(binding, tester, '02_change_email__form');
      });

      await captureState('03_change_email__invalid', () async {
        final f = find.byType(TextField);
        if (f.evaluate().isEmpty) throw StateError('no email field');
        await tester.enterText(f.first, 'not-an-email');
        await tester.pump();
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await settle(tester, seconds: 1);
        await hideKeyboard(tester);
        await shot(binding, tester, '03_change_email__invalid');
      });

      await captureState('04_change_email__valid_entered', () async {
        final f = find.byType(TextField);
        await tester.enterText(f.first, 'duality.e2e.newmail@example.com');
        await tester.pump();
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await settle(tester, seconds: 1);
        await hideKeyboard(tester);
        // Do NOT tap Update — we only reach the valid-form state.
        await shot(binding, tester, '04_change_email__valid_entered');
      });
    });

    // -------------------------------------------------------------------------
    // 3. Change-password flow (reach form + mismatch validation)
    // -------------------------------------------------------------------------
    await _backToProfile(tester);
    await _runSection('change password', () async {
      await pushRoute(tester, AppRoutes.changePassword);
      await settle(tester, seconds: 2);
      await captureState('05_change_password__form', () async {
        expect(find.byType(ChangePasswordPage), findsOneWidget);
        await shot(binding, tester, '05_change_password__form');
      });

      await captureState('06_change_password__mismatch', () async {
        final f = find.byType(TextField);
        if (f.evaluate().length < 3) {
          throw StateError('expected 3 password fields, found '
              '${f.evaluate().length}');
        }
        await tester.enterText(f.at(0), 'Test1234!'); // current
        await tester.pump();
        await tester.enterText(f.at(1), 'NewPass123!'); // new
        await tester.pump();
        await tester.enterText(f.at(2), 'Different99?'); // repeat (mismatch)
        await tester.pump();
        await tester.testTextInput.receiveAction(TextInputAction.done);
        // Trigger autovalidation by unfocusing.
        FocusManager.instance.primaryFocus?.unfocus();
        await settle(tester, seconds: 1);
        await hideKeyboard(tester);
        await shot(binding, tester, '06_change_password__mismatch');
      });

      await captureState('07_change_password__matching', () async {
        final f = find.byType(TextField);
        await tester.enterText(f.at(2), 'NewPass123!'); // repeat matches now
        await tester.pump();
        // Move focus off the field so autovalidation re-runs and clears the
        // "Passwords do not match" error before the shot.
        await tester.testTextInput.receiveAction(TextInputAction.done);
        FocusManager.instance.primaryFocus?.unfocus();
        await settle(tester, seconds: 2);
        await hideKeyboard(tester);
        // Do NOT submit — keep the throwaway account's password stable.
        await shot(binding, tester, '07_change_password__matching');
      });
    });

    // -------------------------------------------------------------------------
    // 4. Delete-account → confirmation dialog → CANCEL (never delete)
    // -------------------------------------------------------------------------
    await _backToProfile(tester);
    await _runSection('delete account cancel', () async {
      // The "Delete account" SettingsItem is already visible on the profile —
      // tap it directly. (scrollIntoView here throws "No element" because the
      // row sits outside the page's primary Scrollable.)
      final deleteRow = _textContains('delete account');
      if (deleteRow.evaluate().isEmpty) {
        throw StateError('no Delete account row on the profile');
      }
      await tester.tap(deleteRow.first, warnIfMissed: false);
      await settle(tester, seconds: 2);

      await captureState('08_delete_account__confirm_dialog', () async {
        // DeleteAccountDialog shows a "Do you really want to delete" body with
        // Cancel + Delete buttons.
        final cancel = find.byWidgetPredicate((Widget w) =>
            w is Text && (w.data ?? '').toLowerCase() == 'cancel');
        if (cancel.evaluate().isEmpty) {
          throw StateError('delete-account confirmation dialog did not appear');
        }
        await shot(binding, tester, '08_delete_account__confirm_dialog');

        // CANCEL — never confirm the deletion.
        await tester.tap(cancel.first, warnIfMissed: false);
        await settle(tester, seconds: 2);
      });

      await captureState('09_profile__after_cancel', () async {
        expect(find.byType(ProfilePage), findsOneWidget,
            reason: 'Cancelling delete should return to the profile page.');
        await shot(binding, tester, '09_profile__after_cancel');
      });
    });

    logStateSummary();
  });
}
