import 'package:duality/features/auth/data/models/login_model.dart';
import 'package:equatable/equatable.dart';

class LoginEntity extends Equatable {
  final String username;
  final String password;

  const LoginEntity({
    required this.username,
    required this.password,
  });

  @override
  List<Object?> get props => [
    username,
    password,
  ];

  LoginModel toModel() => LoginModel(
    username: username,
    password: password,
  );
}
