import 'package:equatable/equatable.dart';

class SignUpEntity extends Equatable {
  final String email;
  final String password;
  final String? firstName;
  final String? lastName;
  final String? referralCode;
  final String? referrerUserId;

  const SignUpEntity({
    required this.email,
    required this.password,
    this.firstName,
    this.lastName,
    this.referralCode,
    this.referrerUserId,
  });

  @override
  List<Object?> get props => [
    email,
    password,
    firstName,
    lastName,
    referralCode,
    referrerUserId,
  ];
}
