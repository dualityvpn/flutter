import 'package:duality/features/profile/data/models/user_status.dart';
import 'package:equatable/equatable.dart';

/// What a typed code gave the account.
sealed class RedeemedCodeEntity extends Equatable {
  const RedeemedCodeEntity();

  @override
  List<Object?> get props => [];
}

/// A voucher key: a subscription of [accessLevel] until [accessUntil]. The tier itself reaches the
/// profile through the backend's Adapty webhook, so the profile is reloaded rather than set from this.
class VoucherRedeemedEntity extends RedeemedCodeEntity {
  final AccessLevel accessLevel;
  final DateTime accessUntil;

  const VoucherRedeemedEntity({
    required this.accessLevel,
    required this.accessUntil,
  });

  @override
  List<Object?> get props => [accessLevel, accessUntil];
}

/// A referral or promo code: bonus traffic for the account.
class ReferralAppliedEntity extends RedeemedCodeEntity {
  const ReferralAppliedEntity();
}
