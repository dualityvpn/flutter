import 'dart:io';

import 'package:integration_test/integration_test_driver_extended.dart';

/// Screenshot capture normally happens host-side: a process that tails the
/// drive's stdout for `E2E-SHOT:` / `E2E-CMD:` markers runs
/// `adb exec-out screencap` / `adb shell` commands immediately
/// (docs/E2E_TESTING.md).
/// That's because on-device `convertFlutterSurfaceToImage()` deadlocks on
/// current emulator images, and this `onScreenshot` callback would only run
/// after the whole test finished anyway (on Android, screenshots are delivered
/// in the final response data, not mid-run).
///
/// The callback is kept for completeness: if a test ever calls
/// `binding.takeScreenshot` directly, the PNGs land in build/integration_test_screens/.
Future<void> main() async {
  await integrationDriver(
    onScreenshot: (String name, List<int> bytes, [Map<String, Object?>? args]) async {
      final File file = File('build/integration_test_screens/$name.png');
      file.parent.createSync(recursive: true);
      await file.writeAsBytes(bytes, flush: true);
      return true;
    },
  );
}
