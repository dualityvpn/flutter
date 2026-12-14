import 'package:adapty_flutter/adapty_flutter.dart';
import 'package:duality/core/services/adapty/adapty_service.dart';
import 'package:duality/core/services/installation/installation_service.dart';
import 'package:duality/core/services/logger/logger_service.dart';
import 'package:duality/core/services/paywall/paywall_presentation_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockAdapty extends Mock implements AdaptyService {}

class _MockAdaptyUI extends Mock implements AdaptyUI {}

class _MockLogger extends Mock implements LoggerService {}

class _MockInstallation extends Mock implements InstallationService {}

/// Where the install pays on the website, no store paywall is loaded or shown.
void main() {
  test('connect and traffic-exhausted never touch Adapty on a web-checkout install', () async {
    final adapty = _MockAdapty();
    final installation = _MockInstallation();
    when(() => installation.purchaseChannel()).thenAnswer((_) async => PurchaseChannel.webCheckout);
    final service = PaywallPresentationServiceImpl(adapty, _MockAdaptyUI(), _MockLogger(), installation);

    expect(await service.canPerformConnect(), isTrue);
    await service.showTrafficExhaustedPaywall();

    verifyZeroInteractions(adapty);
  });
}
