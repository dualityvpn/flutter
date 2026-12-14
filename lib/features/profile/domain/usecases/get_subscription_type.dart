import 'package:duality/features/profile/data/models/user_status.dart';
import 'package:duality/features/profile/domain/entities/limits_entity.dart';
import 'package:duality/features/profile/domain/entities/profile_entity.dart';
import 'package:duality/features/profile/domain/entities/subscription_type_entity.dart';
import 'package:injectable/injectable.dart';

@injectable
class GetSubscriptionTypeUseCase {

  SubscriptionType? call(GetSubscriptionTypeParams params) {
    final profile = params.profile;
    final limits = params.limits;

    if (profile == null) return null;

    final subscription = profile.status;
    final maxUsage = limits?.limits.maxUsage;
    final isActiveUntil = subscription.activeUntil;
    final isSuspended = limits?.isSuspended ?? false;
    final nextReset = limits?.limits.nextReset;

    switch (subscription.accessLevelId) {
      case AccessLevel.premium:
        if (isActiveUntil != null || subscription.isLifetime) {
          return SubscriptionType.premium;
        } else if (maxUsage != null) {
          return SubscriptionType.package;
        }
        break;
      case AccessLevel.basic:
        return SubscriptionType.basic;
      case null:
        // When access_level_id is null:
        // 1. Premium Subscription (recurring): is_premium=true, next_reset exists
        // 2. Premium Package (one-time): is_premium=true, next_reset=null
        // 3. Free: is_premium=false
        if (subscription.isPremium) {
          if (nextReset != null) {
            return SubscriptionType.premium;  // Recurring premium subscription
          } else if (maxUsage != null) {
            return SubscriptionType.package;  // One-time premium package
          }
        }
        return SubscriptionType.free;
    }

    return null;
  }
}

class GetSubscriptionTypeParams {
  final ProfileEntity? profile;
  final LimitsEntity? limits;
  
  const GetSubscriptionTypeParams({
    required this.profile,
    required this.limits,
  });
}