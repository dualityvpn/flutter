import 'package:duality/core/navigation/app_routes.dart';
import 'package:duality/core/theme/app_themes.dart';
import 'package:duality/features/service_plan/presentation/widgets/limit_exhausted.dart';
import 'package:duality/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

void main() {
  setUp(() async {
    await S.load(const Locale('en'));
  });

  /// The card on a page of its own, with the referral screen under it as in the app.
  Future<void> pumpCard(WidgetTester tester) async {
    final GoRouter router = GoRouter(
      initialLocation: '/dashboard',
      routes: <RouteBase>[
        GoRoute(
          path: '/dashboard',
          builder: (context, state) => const Scaffold(body: LimitExhausted()),
          routes: <RouteBase>[
            GoRoute(
              path: AppRoutes.referral.path,
              name: AppRoutes.referral.name,
              builder: (context, state) => const Scaffold(body: Text('referral')),
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      MaterialApp.router(
        theme: AppThemes.light,
        locale: const Locale('en'),
        supportedLocales: S.delegate.supportedLocales,
        localizationsDelegates: const [
          S.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        routerConfig: router,
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('the limit card offers a month of Premium for inviting a friend', (tester) async {
    await pumpCard(tester);

    expect(find.text(S.current.dashboardLimitExhaustedInviteTitle), findsOneWidget);
    expect(find.text(S.current.dashboardLimitExhaustedInviteButton), findsOneWidget);
    expect(find.text(S.current.dashboardLimitExhaustedButtonTitle), findsOneWidget);
  });

  testWidgets('"Invite a friend" opens the referral screen', (tester) async {
    await pumpCard(tester);

    await tester.tap(find.text(S.current.dashboardLimitExhaustedInviteButton));
    await tester.pumpAndSettle();

    expect(find.text('referral'), findsOneWidget);
  });
}
