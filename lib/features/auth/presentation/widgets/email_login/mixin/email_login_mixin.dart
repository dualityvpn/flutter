part of 'package:duality/features/auth/presentation/widgets/email_login/email_login_form.dart';

mixin EmailLoginMixin on State<EmailLoginForm> {
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final FocusNode emailFocusNode = FocusNode();
  final FocusNode passwordFocusNode = FocusNode();

  late final LoginByEmailBloc _bloc = context.read<LoginByEmailBloc>();

  AutovalidateMode? autovalidateMode;
  bool formIsValid = false;

  @override
  void initState() {
    super.initState();
    emailController.addListener(emailControllerListener);
    passwordController.addListener(passwordControllerListener);
    emailFocusNode.addListener(emailFocusListener);
    passwordFocusNode.addListener(passwordFocusListener);
  }

  void emailControllerListener() {
    if (EmailValidator.validateEmailIsEntered(emailController.text) == null && !formIsValid ||
        EmailValidator.validateEmailIsEntered(emailController.text) != null && formIsValid) {
      formIsValid = !formIsValid;
      setState(() {});
    }
  }

  void emailFocusListener() {
    if (autovalidateMode != null) return;
    if (!emailFocusNode.hasFocus) {
      autovalidateMode = AutovalidateMode.always;
      setState(() {});
    }
  }

  void passwordFocusListener() {
    if (autovalidateMode != null) return;
    if (!formIsValid &&
        EmailValidator.validateEmailIsEntered(emailController.text) == null &&
        passwordController.text.isNotEmpty) {
      formIsValid = true;
      if (!passwordFocusNode.hasFocus) {
        autovalidateMode = AutovalidateMode.always;
      }
      setState(() {});
    } else if (formIsValid &&
        (EmailValidator.validateEmailIsEntered(emailController.text) != null || passwordController.text.isEmpty)) {
      formIsValid = false;
      if (!passwordFocusNode.hasFocus) {
        autovalidateMode = AutovalidateMode.always;
      }
      setState(() {});
    } else {
      if (!passwordFocusNode.hasFocus) {
        autovalidateMode = AutovalidateMode.always;
        setState(() {});
      }
    }
  }

  void passwordControllerListener() => emailControllerListener();

  void login() => _bloc.add(
    EmailLoginEvent(
      email: emailController.text.trim().toLowerCase(),
      password: passwordController.text,
    ),
  );

  @override
  void dispose() {
    emailFocusNode.removeListener(emailFocusListener);
    passwordFocusNode.removeListener(passwordFocusListener);
    emailFocusNode.dispose();
    passwordFocusNode.dispose();
    super.dispose();
  }
}
