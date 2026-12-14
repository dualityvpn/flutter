import 'package:duality/core/services/logger/logger_service.dart';
import 'package:duality/core/services/system_vpn_settings/system_vpn_settings_service_impl.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockLoggerService extends Mock implements LoggerService {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const MethodChannel channel = MethodChannel('com.duality.vpn/tunnel');
  final List<MethodCall> calls = [];
  late _MockLoggerService logger;

  setUp(() {
    calls.clear();
    logger = _MockLoggerService();
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  void answerWith(Future<Object?> Function(MethodCall call) handler) {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) {
      calls.add(call);
      return handler(call);
    });
  }

  test('on Android it asks the native side to open the system VPN settings', () async {
    answerWith((_) async => null);

    await SystemVpnSettingsServiceImpl.forPlatform(logger, isAndroid: true).openVpnSettings();

    expect(calls.map((call) => call.method), ['openVpnSettings']);
  });

  test('on other platforms it does not call the native side', () async {
    answerWith((_) async => null);

    await SystemVpnSettingsServiceImpl.forPlatform(logger, isAndroid: false).openVpnSettings();

    expect(calls, isEmpty);
  });

  test('a native error is logged, not thrown', () async {
    answerWith((_) async => throw PlatformException(code: 'VPN_SETTINGS_UNAVAILABLE'));

    await SystemVpnSettingsServiceImpl.forPlatform(logger, isAndroid: true).openVpnSettings();

    verify(() => logger.handle(any(), msg: any(named: 'msg'))).called(1);
  });
}
