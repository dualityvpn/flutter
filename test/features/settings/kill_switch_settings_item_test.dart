import 'package:duality/core/theme/app_themes.dart';
import 'package:duality/features/settings/presentation/widgets/kill_switch_settings_item.dart';
import 'package:duality/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const Size narrowPhone = Size(320, 640);

  for (final Locale locale in const [Locale('en'), Locale('ru'), Locale('ar')]) {
    group('kill switch row (${locale.languageCode})', () {
      setUp(() async {
        await S.load(locale);
      });

      Future<void> pump(WidgetTester tester, VoidCallback onPressed) async {
        tester.view.physicalSize = narrowPhone;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          MaterialApp(
            theme: AppThemes.light,
            locale: locale,
            supportedLocales: S.delegate.supportedLocales,
            localizationsDelegates: const [
              S.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: Scaffold(
              body: SingleChildScrollView(
                child: KillSwitchSettingsItem(onPressed: onPressed),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      testWidgets('shows the title and the whole system-setting sentence', (tester) async {
        await pump(tester, () {});

        expect(find.text(S.current.settingsKillSwitchTitle), findsOneWidget);
        expect(find.text(S.current.settingsKillSwitchSystemDescription), findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      testWidgets('a tap opens the system VPN settings', (tester) async {
        int taps = 0;
        await pump(tester, () => taps++);

        await tester.tap(find.text(S.current.settingsKillSwitchTitle));

        expect(taps, 1);
      });
    });
  }
}
