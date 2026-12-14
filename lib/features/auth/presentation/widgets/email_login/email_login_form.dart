import 'package:duality/core/navigation/app_routes.dart';
import 'package:duality/features/auth/domain/entities/email_validator.dart';
import 'package:duality/features/auth/presentation/bloc/login_by_email/login_by_email_bloc.dart';
import 'package:duality/features/auth/presentation/widgets/email_form_field.dart';
import 'package:duality/features/auth/presentation/widgets/password_form_field.dart';
import 'package:duality/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

part 'package:duality/features/auth/presentation/widgets/email_login/mixin/email_login_mixin.dart';

class EmailLoginForm extends StatefulWidget {
  const EmailLoginForm({super.key});

  @override
  State<EmailLoginForm> createState() => _EmailLoginFormState();
}

class _EmailLoginFormState extends State<EmailLoginForm> with EmailLoginMixin {
  @override
  Widget build(BuildContext context) {
    return Form(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          EmailFormField(
            controller: emailController,
            autovalidateMode: autovalidateMode,
            focusNode: emailFocusNode,
            validator: EmailValidator.validateEmailIsEntered,
          ),
          const SizedBox(height: 12.0),
          PasswordFormField(
            passwordController: passwordController,
            passwordFocusNode: passwordFocusNode,
            autovalidateMode: autovalidateMode,
          ),
          const SizedBox(height: 2.0),
          TextButton(
            onPressed: () => context.pushNamed(AppRoutes.resetPassword.name),
            child: Text(S.current.signInForgotPassword),
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: formIsValid ? login : null,
            child: Text(S.current.signInTitleButton),
          ),
        ],
      ),
    );
  }
}
