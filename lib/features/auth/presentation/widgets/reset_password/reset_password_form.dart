import 'package:duality/core/extensions/context_extension.dart';
import 'package:duality/core/theme/app_styles_theme.dart';
import 'package:duality/core/ui/app_colors.dart';
import 'package:duality/features/auth/domain/entities/email_validator.dart';
import 'package:duality/features/auth/presentation/bloc/change_password/reset_password_bloc.dart';
import 'package:duality/features/auth/presentation/widgets/email_form_field.dart';
import 'package:duality/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

part 'package:duality/features/auth/presentation/widgets/reset_password/mixin/reset_password_form_mixin.dart';

class ResetPasswordForm extends StatefulWidget {
  final bool mailWasSent;

  const ResetPasswordForm({
    super.key,
    required this.mailWasSent,
  });

  @override
  State<ResetPasswordForm> createState() => _ResetPasswordFormState();
}

class _ResetPasswordFormState extends State<ResetPasswordForm> with ResetPasswordFormMixin {
  @override
  Widget build(BuildContext context) {
    final AppStylesTheme? styles = context.styles;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Spacer(flex: 8),
        Text(
          S.current.recoverAccountWelcome,
          textAlign: TextAlign.center,
          style: styles?.displayLarge.copyWith(color: AppColors.white),
        ),
        Text(
          S.current.recoverAccountPrompt,
          textAlign: TextAlign.center,
          style: styles?.titleMedium,
        ),
        const Spacer(flex: 82),
        EmailFormField(
          controller: emailController,
          focusNode: emailFocusNode,
          autovalidateMode: autovalidateMode,
          validator: EmailValidator.validateEmailIsEntered,
        ),
        const Spacer(flex: 387),
        if (widget.mailWasSent) ...[
          ValueListenableBuilder(
            valueListenable: emailController,
            builder: (BuildContext context, TextEditingValue value, Widget? child) => TextButton(
              onPressed: EmailValidator.validateEmailIsEntered(value.text) == null ? resetPassword : null,
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(text: '${S.current.recoverAccountResendPrompt.trimRight()} '),
                    TextSpan(
                      text: S.current.recoverAccountResendButton,
                      style: const TextStyle(color: AppColors.white),
                    ),
                  ],
                ),
                textAlign: TextAlign.center,
                style: styles?.titleMedium.copyWith(color: AppColors.gray),
              ),
            ),
          ),
          const SizedBox(height: 10.0),
        ],
        ValueListenableBuilder(
          valueListenable: emailController,
          builder: (BuildContext context, TextEditingValue value, Widget? child) => ElevatedButton(
            onPressed: widget.mailWasSent
                ? null
                : EmailValidator.validateEmailIsEntered(value.text) == null
                ? resetPassword
                : null,
            child: Text(S.current.recoverAccountTitleButton),
          ),
        ),
        const SizedBox(height: 16.0),
      ],
    );
  }
}
