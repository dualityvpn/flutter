part of 'package:duality/features/auth/presentation/widgets/email_login/email_login_body.dart';

mixin EmailLoginBodyMixin on State<EmailLoginBody> {
  late final LoginByEmailBloc _bloc = context.read<LoginByEmailBloc>();

  void loginByGoogle() {
    _bloc.add(const LoginByEmailEvent.googleLogin());
  }
}
