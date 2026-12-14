import 'package:duality/core/constants/environment_constants.dart';
import 'package:duality/core/extensions/context_extension.dart';
import 'package:duality/core/navigation/app_routes.dart';
import 'package:duality/core/theme/app_styles_theme.dart';
import 'package:duality/core/ui/app_colors.dart';
import 'package:duality/features/auth/domain/entities/email_validator.dart';
import 'package:duality/features/auth/domain/entities/password_validator.dart';
import 'package:duality/features/auth/domain/entities/sign_up_entity.dart';
import 'package:duality/features/auth/presentation/bloc/registration/registration_bloc.dart';
import 'package:duality/features/auth/presentation/widgets/email_form_field.dart';
import 'package:duality/features/auth/presentation/widgets/email_registration/linked_sentence.dart';
import 'package:duality/features/auth/presentation/widgets/login_text_button.dart';
import 'package:duality/features/auth/presentation/widgets/password_form_field.dart';
import 'package:duality/features/shared/domain/entities/web_view_params.dart';
import 'package:duality/features/shared/presentation/widgets/checkbox_row.dart';
import 'package:duality/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

part 'package:duality/features/auth/presentation/widgets/email_registration/mixin/email_registration_mixin.dart';

class EmailRegistrationBody extends StatefulWidget {
  const EmailRegistrationBody({super.key});

  @override
  State<EmailRegistrationBody> createState() => _EmailRegistrationBodyState();
}

class _EmailRegistrationBodyState extends State<EmailRegistrationBody>
    with EmailRegistrationMixin {
  @override
  Widget build(BuildContext context) {
    final AppStylesTheme? styles = context.styles;

    return BlocListener<RegistrationBloc, RegistrationState>(
      listenWhen: (p, c) =>
          p.mainScreenName != c.mainScreenName && c.mainScreenName != null,
      listener: navigationListener,
      child: CustomScrollView(
        slivers: [
          SliverFillRemaining(
            hasScrollBody: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Spacer(flex: 8),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        S.current.signUpRegistrationWelcome,
                        textAlign: TextAlign.center,
                        style: styles?.displayLarge.copyWith(
                          color: AppColors.white,
                        ),
                      ),
                      Text(
                        S.current.signUpSubtitle,
                        textAlign: TextAlign.center,
                        style: styles?.titleMedium,
                      ),
                    ],
                  ),
                ),
                const Spacer(flex: 102),
                Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Column(
                          children: [
                            EmailFormField(
                              controller: emailController,
                              focusNode: emailFocusNode,
                              textInputAction: TextInputAction.next,
                              autovalidateMode: autovalidateMode,
                            ),
                            const SizedBox(height: 12.0),
                            PasswordFormField(
                              passwordController: passwordController,
                              repeatPasswordController:
                                  repeatPasswordController,
                              textInputAction: TextInputAction.done,
                              autovalidateMode: autovalidateMode ?? AutovalidateMode.onUserInteraction,
                              passwordFocusNode: passwordFocusNode,
                              repeatPasswordFocusNode: repeatPasswordFocusNode,
                              validator: PasswordValidator.validatePassword,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8.0),
                      CheckboxRow(
                        value: agreeWithTermsAndConditions,
                        onChanged: switchAgeementTermsAndConditions,
                        onPressed: openTermsAndConditions,
                        child: LinkedSentence(
                          sentence: S.current.signUpRegistrationToC(S.current.settingsTermsOfService),
                          link: S.current.settingsTermsOfService,
                          style: styles?.bodySmall,
                        ),
                      ),
                      CheckboxRow(
                        value: agreeWithPrivacyPolicy,
                        onChanged: switchAgeementPrivacyPolicy,
                        onPressed: openPrivacyPolicy,
                        child: LinkedSentence(
                          sentence: S.current.signUpRegistrationPrivacy(S.current.signUpRegistrationPrivacyPolicy),
                          link: S.current.signUpRegistrationPrivacyPolicy,
                          style: styles?.bodySmall.copyWith(
                            color: AppColors.gray,
                          ),
                        ),
                      ),
                      CheckboxRow(
                        value: agreeWithBandwidthPolicy,
                        onChanged: switchAgeementBandwidthPolicy,
                        onPressed: openBandwidthPolicy,
                        child: LinkedSentence(
                          sentence: S.current.signUpRegistrationBandwidth(S.current.signUpRegistrationBandwidthPolicy),
                          link: S.current.signUpRegistrationBandwidthPolicy,
                          style: styles?.bodySmall.copyWith(
                            color: AppColors.gray,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(flex: 159),
                Padding(
                  padding: const EdgeInsets.only(
                    left: 16.0,
                    right: 16.0,
                    bottom: 16.0,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const LoginTextButton(),
                      ElevatedButton(
                        onPressed: isValid ? submit : null,
                        child: Text(S.current.signInNoAccountSignUp),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
