import 'package:duality/core/navigation/app_routes.dart';
import 'package:duality/core/theme/app_themes.dart';
import 'package:duality/features/router_setup/domain/router_setup_guide.dart';
import 'package:duality/features/router_setup/presentation/pages/router_setup_page.dart';
import 'package:duality/features/service_plan/presentation/widgets/drawer_menu.dart';
import 'package:duality/features/shared/domain/entities/web_view_params.dart';
import 'package:duality/generated/l10n.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

const String guideUrl = 'https://example.com/router';

/// The channel share_plus sends the share sheet request on.
const MethodChannel shareChannel = MethodChannel('dev.fluttercommunity.plus/share');

void main() {
  late List<MethodCall> shareCalls;

  setUp(() async {
    await S.load(const Locale('en'));

    shareCalls = <MethodCall>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      shareChannel,
      (MethodCall call) async {
        shareCalls.add(call);
        return 'dev.fluttercommunity.plus/share/unavailable';
      },
    );
  });

  tearDown(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(shareChannel, null);
  });

  /// The drawer's menu on a page of its own, the router setup page under it as in the app, and
  /// the in-app browser replaced by the address it was asked to open.
  Future<void> pumpMenu(WidgetTester tester) async {
    final GoRouter router = GoRouter(
      initialLocation: '/menu',
      routes: <RouteBase>[
        GoRoute(
          path: '/menu',
          builder: (context, state) => const Scaffold(body: DrawerMenu()),
          routes: <RouteBase>[
            GoRoute(
              path: AppRoutes.routerSetup.path,
              name: AppRoutes.routerSetup.name,
              builder: (context, state) => const RouterSetupPage(guideUrl: guideUrl),
            ),
          ],
        ),
        GoRoute(
          path: AppRoutes.webview.path,
          name: AppRoutes.webview.name,
          builder: (context, state) => Scaffold(body: Text('webview ${(state.extra! as WebViewParams).url}')),
        ),
      ],
    );
    addTearDown(router.dispose);
    // A narrow phone, as the drawer is.
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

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

  Future<void> openRouterSetup(WidgetTester tester) async {
    await pumpMenu(tester);
    await tester.tap(find.text(S.current.routerTitle));
    await tester.pumpAndSettle();
  }

  /// Runs [body] on the router setup screen. The app bar's back button ("Back" next to an arrow)
  /// has a fixed width laid out for the app's font; the square glyphs of the test font overflow
  /// it on every page with that app bar. That overflow, and only that one, is not reported.
  Future<void> onRouterSetup(WidgetTester tester, Future<void> Function() body) async {
    final FlutterExceptionHandler? report = FlutterError.onError;
    FlutterError.onError = (FlutterErrorDetails details) {
      final bool backButtonOverflow =
          details.exceptionAsString().contains('overflowed') &&
          details.toDiagnosticsNode().toStringDeep().contains('AppBarLeadingButton');
      if (!backButtonOverflow) {
        report?.call(details);
      }
    };
    try {
      await openRouterSetup(tester);
      await body();
    } finally {
      FlutterError.onError = report;
    }
  }

  test('the guide is the site page /router', () {
    expect(RouterSetupGuide.path, '/router');
    expect(RouterSetupGuide.url, endsWith('/router'));
  });

  group('side menu', () {
    testWidgets('shows the router row with the New badge', (tester) async {
      await pumpMenu(tester);

      expect(find.text(S.current.accountTitle), findsOneWidget);
      expect(find.text(S.current.settingsTitle), findsOneWidget);
      expect(find.text(S.current.routerTitle), findsOneWidget);
      expect(find.text(S.current.settingsNew), findsOneWidget);
    });

    testWidgets('the router row opens the router setup screen', (tester) async {
      await onRouterSetup(tester, () async {
        expect(find.byType(RouterSetupPage), findsOneWidget);
        expect(find.text(S.current.routerDescription), findsOneWidget);
        expect(find.text(S.current.routerSupported), findsOneWidget);
        expect(find.text(S.current.routerComputer), findsOneWidget);
        expect(find.text(S.current.routerOpenGuide), findsOneWidget);
        expect(find.text(S.current.routerSendLink), findsOneWidget);
      });
    });
  });

  group('router setup screen', () {
    testWidgets('"Open the guide" opens the guide in the in-app browser', (tester) async {
      await onRouterSetup(tester, () async {
        await tester.tap(find.text(S.current.routerOpenGuide));
        await tester.pumpAndSettle();

        expect(find.text('webview $guideUrl'), findsOneWidget);
        expect(shareCalls, isEmpty);
      });
    });

    testWidgets('"Send the link to myself" opens the share sheet with the guide\'s link', (tester) async {
      await onRouterSetup(tester, () async {
        await tester.tap(find.text(S.current.routerSendLink));
        await tester.pumpAndSettle();

        expect(shareCalls, hasLength(1));
        expect(shareCalls.single.method, 'share');
        expect((shareCalls.single.arguments as Map<Object?, Object?>)['uri'], guideUrl);
        expect(find.byType(RouterSetupPage), findsOneWidget);
      });
    });
  });
}
