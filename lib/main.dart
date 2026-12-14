import 'dart:async';

import 'package:duality/core/di/injectable.dart';
import 'package:duality/core/services/connectivity/connectivity_hosts_service.dart';
import 'package:duality/core/services/logger/logger_service.dart';
import 'package:duality/core/services/paywall/paywall_presentation_service.dart';
import 'package:duality/features/application/presentation/app.dart';
import 'package:duality/features/application/presentation/bloc/app_bloc.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

/// Held so integration tests can release it in teardown — flutter_test fails
/// any test that leaves a live SemanticsHandle behind. Production never
/// touches it.
SemanticsHandle? semanticsHandle;

void main() async {
  Future<void> body() async {
    WidgetsFlutterBinding.ensureInitialized();
    // Expose Flutter widget tree to Android accessibility tools (uiautomator,
    // Talkback, etc.). Required for E2E tooling that finds elements by label.
    semanticsHandle = SemanticsBinding.instance.ensureSemantics();

    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
      ),
    );
    const String kDev = 'dev';

    const bool isDev = appFlavor == kDev;
    await configureDependencies(
      isDev ? Environment.dev : Environment.prod,
    );

    // Fetch remote config (non-blocking)
    // AppConfigService is already initialized via @PostConstruct
    unawaited(getIt<ConnectivityHostsService>().fetchAndUpdateConfig());

    debugPrint('Flutter main() started in debug mode');

    runApp(
      BlocProvider(
        create: (context) => getIt<AppBloc>()..add(const AppEvent.init()),
        child: const App(),
      ),
    );

    // Debug builds only: `--dart-define=SHOW_PAYWALL_QA=<placementId>` opens that
    // placement's paywall on start, without login, for screenshots.
    const String paywallQaPlacementId = String.fromEnvironment('SHOW_PAYWALL_QA');
    if (kDebugMode && paywallQaPlacementId.isNotEmpty) {
      unawaited(getIt<PaywallPresentationService>().showQaPaywall(paywallQaPlacementId));
    }
  }

  void onError(Object e, StackTrace s) => getIt<LoggerService>().handle(e, stackTrace: s);

  await runZonedGuarded(body, onError);
}
