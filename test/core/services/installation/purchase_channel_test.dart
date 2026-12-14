import 'package:duality/core/services/installation/installation_service.dart';
import 'package:duality/core/services/installation/installation_service_impl.dart';
import 'package:duality/core/services/logger/logger_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockLogger extends Mock implements LoggerService {}

/// How each install pays: Google Play through the store, an APK and Windows on the website.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('com.duality.vpn/tunnel');
  bool? installedFromApk;

  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      channel,
      (call) async => call.method == 'isInstalledFromApk' ? installedFromApk : null,
    );
  });

  tearDown(() => debugDefaultTargetPlatformOverride = null);

  Future<PurchaseChannel> channelOn(TargetPlatform platform) {
    debugDefaultTargetPlatformOverride = platform;
    return InstallationServiceImpl(_MockLogger()).purchaseChannel();
  }

  test('Android from Google Play pays through the store', () async {
    installedFromApk = false;
    expect(await channelOn(TargetPlatform.android), PurchaseChannel.store);
  });

  test('Android installed from an APK pays on the website', () async {
    installedFromApk = true;
    expect(await channelOn(TargetPlatform.android), PurchaseChannel.webCheckout);
  });

  test('iOS pays through the store', () async {
    expect(await channelOn(TargetPlatform.iOS), PurchaseChannel.store);
  });

  test('Windows pays on the website', () async {
    expect(await channelOn(TargetPlatform.windows), PurchaseChannel.webCheckout);
  });
}
