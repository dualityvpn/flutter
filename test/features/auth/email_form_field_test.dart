import 'package:duality/features/auth/presentation/widgets/email_form_field.dart';
import 'package:duality/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUpAll(() async {
    await S.load(const Locale('en'));
  });

  testWidgets('keeps the text as typed', (tester) async {
    final controller = TextEditingController();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: EmailFormField(controller: controller),
        ),
      ),
    );

    await tester.enterText(find.byType(TextFormField), 'User@Example.com ');

    expect(controller.text, 'User@Example.com ');
  });
}
