part of 'package:duality/features/change_password/presentation/pages/change_password_page.dart';

mixin ChangePasswordMixin on State<ChangePasswordPage> {
  final TextEditingController controller = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final TextEditingController repeatPasswordController = TextEditingController();

  final FocusNode focusNode = FocusNode();
  final FocusNode passwordFocusNode = FocusNode();
  final FocusNode repeatPasswordFocusNode = FocusNode();

  late final ChangePasswordBloc _bloc;

  bool formIsValid = false;
  AutovalidateMode? autovalidateMode;

  @override
  void initState() {
    super.initState();
    controller.addListener(fieldsListener);
    passwordController.addListener(fieldsListener);
    repeatPasswordController.addListener(fieldsListener);
    focusNode.addListener(focusListener);
    passwordFocusNode.addListener(passwordFocusListener);
    repeatPasswordFocusNode.addListener(repeatPasswordFocusListener);
    _bloc = context.read<ChangePasswordBloc>();
  }

  void fieldsListener() {
    final currentIsEntered = controller.text.isNotEmpty;
    final passwordIsValid = PasswordValidator.validatePassword(passwordController.text) == null;
    final passwordsMatch = repeatPasswordController.text == passwordController.text;
    final fieldsAreValid = currentIsEntered && passwordIsValid && passwordsMatch;
    if (formIsValid != fieldsAreValid) {
      formIsValid = fieldsAreValid;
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

  void passwordFocusListener() {
    if (autovalidateMode != null) return;
    if (!passwordFocusNode.hasFocus) {
      autovalidateMode = AutovalidateMode.always;
      setState(() {});
    }
  }

  void repeatPasswordFocusListener() {
    if (autovalidateMode != null) return;
    if (!repeatPasswordFocusNode.hasFocus) {
      autovalidateMode = AutovalidateMode.always;
      setState(() {});
    }
  }

  void changePassword() {
    final ChangePasswordModel changePasswordModel = ChangePasswordModel(
      currentPassword: controller.text,
      newPassword: passwordController.text,
      confirmPassword: repeatPasswordController.text,
    );
    _bloc.add(ChangePasswordEvent.change(changePasswordModel));
  }

  @override
  void dispose() {
    focusNode.removeListener(focusListener);
    passwordFocusNode.removeListener(passwordFocusListener);
    repeatPasswordFocusNode.removeListener(repeatPasswordFocusListener);
    focusNode.dispose();
    passwordFocusNode.dispose();
    repeatPasswordFocusNode.dispose();
    super.dispose();
  }
}
