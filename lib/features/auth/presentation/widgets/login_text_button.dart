import 'package:duality/core/extensions/context_extension.dart';
import 'package:duality/core/navigation/app_routes.dart';
import 'package:duality/core/theme/app_styles_theme.dart';
import 'package:duality/core/ui/app_colors.dart';
import 'package:duality/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class LoginTextButton extends StatelessWidget {
  const LoginTextButton({super.key});

  @override
  Widget build(BuildContext context) {
    final AppStylesTheme? styles = context.styles;

    return TextButton(
      onPressed: () => context.pushNamed(AppRoutes.loginByEmail.name),
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(text: '${S.current.signUpAccountPrompt.trimRight()} '),
            TextSpan(
              text: S.current.signInTitleButton,
              style: const TextStyle(color: AppColors.white),
            ),
          ],
        ),
        textAlign: TextAlign.center,
        style: styles?.titleMedium.copyWith(color: AppColors.gray),
      ),
    );
  }
}
