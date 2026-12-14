import 'dart:io';

import 'package:duality/core/services/logger/app_log_sink.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('redactForLog', () {
    test('tokens, e-mail addresses and secret fields do not reach the file', () {
      final line = redactForLog(
        'login user@example.org token=abc.def password: "hunter2" '
        'Authorization: Bearer eyJhbGciOi.eyJzdWIiOi.c2lnbmF0dXJl refresh_token":"r-123"',
      );
      expect(line, isNot(contains('user@example.org')));
      expect(line, isNot(contains('hunter2')));
      expect(line, isNot(contains('abc.def')));
      expect(line, isNot(contains('eyJ')));
      expect(line, isNot(contains('r-123')));
      expect(line, contains('<email>'));
    });

    test('URLs keep host and path, lose the user part and the query', () {
      expect(redactForLog('GET https://bob:pw@api.example.net/v1/touch?platform=windows&key=1 failed'),
          'GET https://api.example.net/v1/touch?<query> failed');
    });

    test('a plain message stays as it is', () {
      expect(redactForLog('connected after 5865 ms'), 'connected after 5865 ms');
    });
  });

  test('the file starts anew past its size limit, the old one kept as .1', () {
    final dir = Directory.systemTemp.createTempSync('app_log');
    addTearDown(() => dir.deleteSync(recursive: true));
    final sink = FileAppLogSink('${dir.path}/app.log', maxBytes: 200);
    for (var i = 0; i < 20; i++) {
      sink.write('INFO', 'line $i with some text to fill the file');
    }
    expect(File('${dir.path}/app.log.1').existsSync(), isTrue);
    expect(File('${dir.path}/app.log').lengthSync(), lessThan(400));
  });
}
