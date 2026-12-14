part of 'package:duality/features/change_email/presentation/pages/change_email_page.dart';

mixin ChangeEmailMixin on State<ChangeEmailPage> {
  final TextEditingController emailController = TextEditingController();
  final FocusNode focusNode = FocusNode();
  late final ChangeEmailBloc _bloc;

  bool formIsValid = false;
  AutovalidateMode? autovalidateMode;

  @override
  void initState() {
    super.initState();
    emailController.addListener(emailListener);
    focusNode.addListener(focusListener);
    _bloc = context.read<ChangeEmailBloc>();
  }

  void emailListener() {
    if (EmailValidator.validateEmail(emailController.text) == null && !formIsValid ||
        EmailValidator.validateEmail(emailController.text) != null && formIsValid) {
      formIsValid = !formIsValid;
      setState(() {});
    }
  }

  void focusListener() {
    if (autovalidateMode != null) return;
    if (!focusNode.hasFocus) {
      autovalidateMode = AutovalidateMode.always;
      setState(() {});
    }
  }

  void changeEmail() {
    final String email = emailController.text.trim().toLowerCase();
    if (EmailValidator.validateEmail(email) == null) {
      _bloc.add(ChangeEmailEvent.change(email));
    }
  }

  @override
  void dispose() {
    focusNode.removeListener(emailListener);
    focusNode.dispose();
    super.dispose();
  }
}
