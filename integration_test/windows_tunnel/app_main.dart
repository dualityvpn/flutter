import 'dart:convert';
import 'dart:io';

import 'package:duality/core/services/vpn/windows/windows_tunnel_platform.dart';
import 'package:duality/features/service_plan/domain/entities/connection_status.dart';

/// The entry point of the test build of the app (`flutter build windows --debug
/// -t integration_test/windows_tunnel/app_main.dart`): the same runner as the app (duality.exe, its
/// manifest and the job object of child_process_job.cpp) and the same tunnel
/// ([WindowsTunnelPlatform.forApp], xray.exe next to the executable), without sign-in and
/// without a window. The tunnel test starts it with
///
///     duality.exe --tunnel-test-hold --config=CONFIG.json --ready=READY.txt
///
/// It connects, writes "connected" (or the error) to the ready file and holds the tunnel until
/// it is killed, which is what the scenario "the app is killed" does. With `--tunnel-test-idle`
/// it only runs, for the scenario "a second start of the app".
Future<void> main(List<String> arguments) async {
  if (arguments.contains('--tunnel-test-idle')) return;
  final args = {
    for (final argument in arguments)
      if (argument.startsWith('--') && argument.contains('='))
        argument.substring(2, argument.indexOf('=')): argument.substring(argument.indexOf('=') + 1),
  };
  final configPath = args['config'];
  final readyPath = args['ready'];
  if (!arguments.contains('--tunnel-test-hold') || configPath == null || readyPath == null) {
    exit(64);
  }
  final ready = File(readyPath);
  try {
    final json = jsonDecode(File(configPath).readAsStringSync()) as Map<String, dynamic>;
    await WindowsTunnelPlatform.forApp().connect(ConfigWithOutbound.fromJson(json));
    ready.writeAsStringSync('connected');
  } on Object catch (e) {
    ready.writeAsStringSync('failed: $e');
    exit(1);
  }
}
