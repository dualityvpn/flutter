part of 'package:duality/features/auth/presentation/widgets/email_registration/email_registration_body.dart';

mixin EmailRegistrationMixin on State<EmailRegistrationBody> {
  final GlobalKey<FormState> formKey = GlobalKey<FormState>();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final TextEditingController repeatPasswordController = TextEditingController();
  final FocusNode emailFocusNode = FocusNode();
  final FocusNode passwordFocusNode = FocusNode();
  final FocusNode repeatPasswordFocusNode = FocusNode();

  late final RegistrationBloc _bloc = context.read<RegistrationBloc>();

  bool agreeWithTermsAndConditions = false;
  bool agreeWithPrivacyPolicy = false;
  bool agreeWithBandwidthPolicy = false;
  bool formIsValid = false;
  AutovalidateMode? autovalidateMode;

  bool get isValid => formIsValid && agreeWithTermsAndConditions && agreeWithPrivacyPolicy && agreeWithBandwidthPolicy;

  @override
  void initState() {
    super.initState();
    emailController.addListener(fieldsListener);
    passwordController.addListener(fieldsListener);
    repeatPasswordController.addListener(fieldsListener);
    emailFocusNode.addListener(emailFocusListener);
    passwordFocusNode.addListener(passwordFocusListener);
    repeatPasswordFocusNode.addListener(repeatPasswordFocusListener);
  }

  void fieldsListener() {
    final emailIsValid = EmailValidator.validateEmail(emailController.text) == null;
    final passwordIsValid = PasswordValidator.validatePassword(passwordController.text) == null;
    final passwordsMatch = repeatPasswordController.text == passwordController.text;
    final fieldsAreValid = emailIsValid && passwordIsValid && passwordsMatch;
    if (formIsValid != fieldsAreValid) {
      formIsValid = fieldsAreValid;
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

  void submit() {
    if (formKey.currentState!.validate() && agreeWithTermsAndConditions && agreeWithPrivacyPolicy && agreeWithBandwidthPolicy) {
      _bloc.add(
        RegistrationEvent.registration(
          SignUpEntity(
            email: emailController.text.trim().toLowerCase(),
            password: passwordController.text,
          ),
        ),
      );
    }
  }

  void switchAgeementTermsAndConditions(bool? value) {
    if (agreeWithTermsAndConditions != (value ?? false)) {
      agreeWithTermsAndConditions = value ?? false;
      setState(() {});
    }
  }

  void switchAgeementPrivacyPolicy(bool? value) {
    if (agreeWithPrivacyPolicy != (value ?? false)) {
      agreeWithPrivacyPolicy = value ?? false;
      setState(() {});
    }
  }

  void switchAgeementBandwidthPolicy(bool? value) {
    if (agreeWithBandwidthPolicy != (value ?? false)) {
      agreeWithBandwidthPolicy = value ?? false;
      setState(() {});
    }
  }

  void openTermsAndConditions() => openWebviewPage(
    url: EnvironmentConstants.termsAndConditionsUrl,
    title: 'Terms & Conditions',
  );

  void openPrivacyPolicy() => openWebviewPage(
    url: EnvironmentConstants.privacyPolicyUrl,
    title: 'Privacy Policy',
  );

  void openBandwidthPolicy() => openWebviewPage(
    url: EnvironmentConstants.bandwidthPolicyUrl,
    title: 'Bandwidth Policy',
  );

  void openWebviewPage({
    required String url,
    required String title,
  }) => context.pushNamed(
    AppRoutes.webview.name,
    extra: WebViewParams(
      url: url,
      title: title,
    ),
  );

  void navigationListener(BuildContext context, RegistrationState state) =>
      state.mainScreenName?.isEmpty ?? true ? null : context.pushReplacementNamed(state.mainScreenName!);

  @override
  void dispose() {
    emailFocusNode.removeListener(emailFocusListener);
    passwordFocusNode.removeListener(passwordFocusListener);
    repeatPasswordFocusNode.removeListener(repeatPasswordFocusListener);
    emailFocusNode.dispose();
    passwordFocusNode.dispose();
    repeatPasswordFocusNode.dispose();
    super.dispose();
  }
}
