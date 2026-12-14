import 'package:duality/core/services/logger/app_log_sink.dart';
import 'package:duality/core/services/magic_link/magic_link_service_impl.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the checkout URL signs in with the code and goes to the site\'s plans', () {
    final url = MagicLinkServiceImpl.checkoutUrl('https://pay.example.net/', 'secret-code');
    expect(url.toString(), 'https://pay.example.net/auth/verify?code=secret-code');
  });

  test('the line written to the log has no sign-in code', () {
    final url = MagicLinkServiceImpl.checkoutUrl('https://pay.example.net', 'secret-code');
    final line = 'Opening the checkout: ${MagicLinkServiceImpl.withoutQuery(url)}';
    expect(line, 'Opening the checkout: https://pay.example.net/auth/verify');
    expect(redactForLog(line), isNot(contains('secret-code')));
  });
}
