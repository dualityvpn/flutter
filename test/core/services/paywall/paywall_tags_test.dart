import 'package:duality/core/services/paywall/paywall_tags.dart';
import 'package:duality/generated/l10n.dart';
import 'package:duality/generated/product_config.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const yearly = PaywallTagProduct(amount: 79.99, price: r'$79.99', trial: '7 days');
  const monthly = PaywallTagProduct(amount: 9.99, price: r'$9.99');
  const storeProducts = {
    ConfigProduct.premiumYearly: yearly,
    ConfigProduct.premiumMonthly: monthly,
  };

  group('PaywallTags', () {
    for (final locale in S.delegate.supportedLocales) {
      test('every tag resolves in ${locale.languageCode}', () async {
        await S.load(locale);

        for (final placement in ConfigPaywallPlacement.values) {
          // Both products with a trial, so that every product tag has text too
          final tags = PaywallTags.resolve(placement, {
            ConfigProduct.premiumYearly: yearly,
            ConfigProduct.premiumMonthly: const PaywallTagProduct(amount: 9.99, price: r'$9.99', trial: '3 days'),
          });

          expect(tags.keys.toSet(), placement.tags.keys.toSet(), reason: placement.id);
          for (final entry in tags.entries) {
            expect(entry.value, isNotEmpty, reason: '${placement.id} ${entry.key}');
            expect(entry.value, isNot(contains('{')), reason: '${placement.id} ${entry.key}');
          }
        }
      });
    }

    test('the title is the placement\'s own string', () async {
      await S.load(const Locale('en'));

      expect(
        PaywallTags.resolve(ConfigPaywallPlacement.onboarding, storeProducts)[ConfigPaywall.titleTag],
        S.current.paywallOnboardingTitle,
      );
      expect(
        PaywallTags.resolve(ConfigPaywallPlacement.trafficOut, storeProducts)[ConfigPaywall.titleTag],
        S.current.paywallTrafficOutTitle,
      );
    });

    test('placeholders are filled from the plans and the store', () async {
      await S.load(const Locale('en'));

      final tags = PaywallTags.resolve(ConfigPaywallPlacement.onboarding, storeProducts);

      expect(tags['PW_F3'], S.current.paywallFeature3(ConfigPremiumPlan.maxDevices));
      expect(tags['PW_F3'], contains('${ConfigPremiumPlan.maxDevices}'));
      expect(tags['PW_TRIAL_YEARLY'], S.current.paywallTrialLine('7 days', r'$79.99', S.current.paywallPlanPerYear));
      // 79.99 against 12 x 9.99 = 119.88 saves 33.27%, shown rounded down
      expect(tags['PW_SAVE'], S.current.paywallPlanSave('33%'));
    });

    test('product tags are empty when there is no offer or no price', () async {
      await S.load(const Locale('en'));

      final tags = PaywallTags.resolve(ConfigPaywallPlacement.onboarding, storeProducts);
      expect(tags['PW_TRIAL_MONTHLY'], isEmpty);

      final withoutProducts = PaywallTags.resolve(ConfigPaywallPlacement.onboarding, {});
      expect(withoutProducts['PW_TRIAL_YEARLY'], isEmpty);
      expect(withoutProducts['PW_TRIAL_MONTHLY'], isEmpty);
      expect(withoutProducts['PW_SAVE'], isEmpty);
      expect(withoutProducts['PW_F1'], S.current.paywallFeature1);
    });

    test('no saving is shown when yearly is not cheaper', () async {
      await S.load(const Locale('en'));

      final tags = PaywallTags.resolve(ConfigPaywallPlacement.onboarding, {
        ConfigProduct.premiumYearly: const PaywallTagProduct(amount: 130, price: r'$130'),
        ConfigProduct.premiumMonthly: monthly,
      });
      expect(tags['PW_SAVE'], isEmpty);
    });
  });
}
