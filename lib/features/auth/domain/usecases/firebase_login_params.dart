import 'package:equatable/equatable.dart';

class FirebaseLoginParams extends Equatable {
  final List<String> scopes;
  final String? referralCode;
  final String? referrerUserId;

  const FirebaseLoginParams({
    required this.scopes,
    this.referralCode,
    this.referrerUserId,
  });

  @override
  List<Object?> get props => [scopes, referralCode, referrerUserId];
}
