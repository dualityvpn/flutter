part of 'package:duality/features/auth/presentation/widgets/reset_password/reset_password_form.dart';

mixin ResetPasswordFormMixin on State<ResetPasswordForm> {
  final TextEditingController emailController = TextEditingController();
  final FocusNode emailFocusNode = FocusNode();

  late final ResetPasswordBloc _bloc = context.read<ResetPasswordBloc>();

  AutovalidateMode? autovalidateMode;

  @override
  void initState() {
    super.initState();
    emailFocusNode.addListener(emailFocusListener);
  }

  void emailFocusListener() {
    if (autovalidateMode != null) return;
    if (!emailFocusNode.hasFocus) {
      autovalidateMode = AutovalidateMode.always;
      setState(() {});
    }
  }

  void resetPassword() {
    final email = emailController.text.trim().toLowerCase();
    if (EmailValidator.validateEmailIsEntered(email) == null) {
      _bloc.add(ResetPasswordEvent.sendMailEvent(email));
    }
  }

  @override
  void dispose() {
    emailFocusNode.removeListener(emailFocusListener);
    emailFocusNode.dispose();
    super.dispose();
  }
}
