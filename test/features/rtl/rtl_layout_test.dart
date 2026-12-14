import 'package:duality/core/formatters/date_formatter.dart';
import 'package:duality/core/theme/app_themes.dart';
import 'package:duality/core/ui/assets_catalog.dart';
import 'package:duality/features/auth/presentation/widgets/email_registration/linked_sentence.dart';
import 'package:duality/features/routing/presentation/widgets/exclude_all_widget.dart';
import 'package:duality/features/service_plan/domain/entities/vpn_connection_entity.dart';
import 'package:duality/features/service_plan/presentation/widgets/drawer_menu_item.dart';
import 'package:duality/features/service_plan/presentation/widgets/time_and_speed.dart';
import 'package:duality/features/service_plan/presentation/widgets/traffic_progress_indicator.dart';
import 'package:duality/features/settings/presentation/widgets/settings_item.dart';
import 'package:duality/features/shared/presentation/widgets/checkbox_row.dart';
import 'package:duality/features/shared/presentation/widgets/custom_radio_button.dart';
import 'package:duality/features/subscriptions/presentation/widgets/subscription_card_widget.dart';
import 'package:duality/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

/// The key widgets laid out in Arabic (right to left) and English (left to
/// right) on a narrow phone: no overflow, and the leading widget sits on the
/// start edge of the language.
void main() {
  const Size narrowPhone = Size(320, 640);

  for (final (Locale locale, TextDirection direction) in const [
    (Locale('ar'), TextDirection.rtl),
    (Locale('en'), TextDirection.ltr),
  ]) {
    final bool rtl = direction == TextDirection.rtl;

    group('${locale.languageCode} (${direction.name})', () {
      setUp(() async {
        await S.load(locale);
      });

      Future<void> pump(WidgetTester tester, Widget child) async {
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
              body: SingleChildScrollView(child: child),
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      /// True when [a] is on the start side of [b] for this direction.
      bool isBefore(WidgetTester tester, Finder a, Finder b) {
        final double ax = tester.getCenter(a).dx;
        final double bx = tester.getCenter(b).dx;
        return rtl ? ax > bx : ax < bx;
      }

      testWidgets('the app follows the direction of the language', (tester) async {
        await pump(tester, const SizedBox());
        expect(Directionality.of(tester.element(find.byType(SizedBox).last)), direction);
      });

      testWidgets('consent lines: checkbox first, the whole sentence fits', (tester) async {
        final String name = S.current.settingsTermsOfService;
        await pump(
          tester,
          Column(
            children: [
              CheckboxRow(
                value: false,
                onChanged: (_) {},
                onPressed: () {},
                child: LinkedSentence(sentence: S.current.signUpRegistrationToC(name), link: name),
              ),
              CheckboxRow(
                value: false,
                onChanged: (_) {},
                onPressed: () {},
                child: LinkedSentence(
                  sentence: S.current.signUpRegistrationPrivacy(S.current.signUpRegistrationPrivacyPolicy),
                  link: S.current.signUpRegistrationPrivacyPolicy,
                ),
              ),
              CheckboxRow(
                value: false,
                onChanged: (_) {},
                onPressed: () {},
                child: LinkedSentence(
                  sentence: S.current.signUpRegistrationBandwidth(S.current.signUpRegistrationBandwidthPolicy),
                  link: S.current.signUpRegistrationBandwidthPolicy,
                ),
              ),
            ],
          ),
        );

        expect(tester.takeException(), isNull);
        expect(isBefore(tester, find.byType(Checkbox).first, find.byType(LinkedSentence).first), isTrue);
        // The document's name is in the sentence, so it renders as the link.
        final RichText text = tester.widget<RichText>(
          find.descendant(of: find.byType(LinkedSentence).first, matching: find.byType(RichText)),
        );
        final TextSpan root = text.text as TextSpan;
        expect((root.children!.first as TextSpan).children!.map((span) => (span as TextSpan).text), contains(name));
      });

      testWidgets('menu row: title first, chevron last and mirrored', (tester) async {
        await pump(
          tester,
          DrawerMenuItem(asset: AssetsCatalog.user, title: S.current.accountTitle, onPressed: () {}),
        );

        expect(tester.takeException(), isNull);
        final Finder chevron = find.byWidgetPredicate(
          (widget) => widget is SvgPicture && widget.matchTextDirection,
        );
        expect(chevron, findsOneWidget);
        expect(isBefore(tester, find.text(S.current.accountTitle), chevron), isTrue);
      });

      testWidgets('settings row: title first, badge and chevron at the end', (tester) async {
        await pump(
          tester,
          SettingsItem(
            title: S.current.changeLanguageTitle,
            asset: AssetsCatalog.languageCircle,
            onPressed: () {},
            badge: Text(S.current.settingsNew),
          ),
        );

        expect(tester.takeException(), isNull);
        expect(isBefore(tester, find.text(S.current.changeLanguageTitle), find.text(S.current.settingsNew)), isTrue);
        final Finder chevron = find.byWidgetPredicate(
          (widget) => widget is SvgPicture && widget.matchTextDirection,
        );
        expect(isBefore(tester, find.text(S.current.settingsNew), chevron), isTrue);
      });

      testWidgets('plan card: radio button on the end edge, no overflow', (tester) async {
        await pump(
          tester,
          SubscriptionCardWidget(
            isSelected: true,
            name: S.current.commonPremium,
            price: r'$1.00',
            features: [S.current.paywallFeature1, S.current.paywallFeature2, S.current.paywallFeature4],
            onPressed: () {},
          ),
        );

        expect(tester.takeException(), isNull);
        expect(isBefore(tester, find.text(S.current.commonPremium), find.byType(CustomRadioButton)), isTrue);
      });

      testWidgets('routing row: label first, radio button last', (tester) async {
        await pump(tester, ExcludeAllWidget(onPressed: () {}, isSelected: false));

        expect(tester.takeException(), isNull);
        expect(
          isBefore(tester, find.text(S.current.customRoutingMainServerExcludeAllTitle), find.byType(CustomRadioButton)),
          isTrue,
        );
      });

      testWidgets('dashboard status: timer first, speed and ping on the end edge', (tester) async {
        await pump(
          tester,
          const TimeAndSpeed(
            vpnConnectionEntity: VpnConnectionEntity(duration: Duration(minutes: 5), speed: 1200, ping: 42),
          ),
        );

        expect(tester.takeException(), isNull);
        expect(
          isBefore(
            tester,
            find.textContaining('00:05:00'),
            find.textContaining(S.current.dashboardConnectedInformationSpeed),
          ),
          isTrue,
        );
      });

      testWidgets('traffic bar fills from the start edge', (tester) async {
        await pump(tester, const TrafficProgressIndicator(percent: 0.25));

        expect(tester.takeException(), isNull);
        final Rect track = tester.getRect(find.byType(TrafficProgressIndicator));
        final Rect fill = tester.getRect(find.byType(FractionallySizedBox));
        expect(fill.width, moreOrLessEquals(track.width * 0.25));
        expect(rtl ? fill.right : fill.left, moreOrLessEquals(rtl ? track.right : track.left));
      });

      testWidgets('dates are in the language, with Western digits', (tester) async {
        await pump(tester, const SizedBox());

        final String date = DateFormatter.format(DateTime(2026, 12, 7));
        expect(date, contains('2026'));
        if (rtl) {
          expect(date, isNot(contains('Dec')));
        }
      });
    });
  }
}
