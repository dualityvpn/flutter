import 'dart:convert';
import 'dart:io';

import 'package:duality/core/services/appsflyer/appsflyer_config.dart';
import 'package:duality/features/referral/data/models/referral_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppsFlyerConfig', () {
    const referrerId = '0b9f3c1e-6c1d-4a5e-9f0a-2f6d1c7e8a90';

    test('invite link carries the referrer under the key the receiving side reads', () {
      final params = AppsFlyerConfig().referralInviteLinkParams(referrerId);

      // What a click on the link delivers back to the app
      final received = ReferralData.fromMap(Map<dynamic, dynamic>.from(params.customParams!));

      expect(AppsFlyerConfig.referrerIdParam, 'referrer_id');
      expect(received.referrerId, referrerId);
      expect(received.promoCode, isNull);
    });

    test('invite link uses the branded OneLink domain of the env file', () {
      final params = AppsFlyerConfig().referralInviteLinkParams(referrerId);

      expect(params.brandDomain, const String.fromEnvironment('appsflyer_one_link_domain'));
      expect(params.customerID, referrerId);
    });

    test('AndroidManifest claims the generated invite link with the OneLink domain and id of the env file', () {
      final manifest = File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
      final gradle = File('android/app/build.gradle.kts').readAsStringSync();

      // The manifest holds no host and no id: both are placeholders ...
      expect(
        manifest,
        matches(
          RegExp(
            r'android:host="\$\{appsflyerOneLinkDomain\}"'
            r'\s+'
            r'android:pathPrefix="/\$\{appsflyerOneLinkId\}"',
          ),
        ),
      );
      // ... that Gradle fills from the same keys the Dart code reads.
      expect(gradle, contains('manifestPlaceholders["appsflyerOneLinkId"] = dartDefines["appsflyer_one_link_id"]'));
      expect(gradle, contains('dartDefines["appsflyer_one_link_domain"]'));
    });

    test('AndroidManifest claims the referral links of the site of the env file', () {
      final manifest = File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
      final gradle = File('android/app/build.gradle.kts').readAsStringSync();

      expect(
        RegExp(r'android:host="\$\{websiteHost\}"\s+android:pathPrefix="/referral"').allMatches(manifest),
        hasLength(2),
      );
      expect(gradle, contains('manifestPlaceholders["websiteHost"]'));
      expect(gradle, contains('dartDefines["website_url"]'));
    });

    test('env files share one set of keys', () {
      final envs = [
        'deps/env/example.json',
        ...['deps/env/prod.json', 'deps/env/dev.json'].where((path) => File(path).existsSync()),
      ];
      Set<String> keysOf(String path) =>
          (jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>).keys.toSet();

      for (final env in envs) {
        expect(keysOf(env), keysOf('deps/env/example.json'), reason: env);
      }
    });
  });
}
