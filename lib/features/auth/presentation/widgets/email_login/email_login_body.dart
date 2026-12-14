import 'package:duality/core/extensions/context_extension.dart';
import 'package:duality/core/navigation/app_routes.dart';
import 'package:duality/core/theme/app_styles_theme.dart';
import 'package:duality/core/ui/app_colors.dart';
import 'package:duality/core/ui/assets_catalog.dart';
import 'package:duality/features/auth/presentation/bloc/login_by_email/login_by_email_bloc.dart';
import 'package:duality/features/auth/presentation/widgets/email_login/custom_divider.dart';
import 'package:duality/features/auth/presentation/widgets/email_login/email_login_form.dart';
import 'package:duality/features/shared/presentation/widgets/custom_button.dart';
import 'package:duality/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/svg.dart';
import 'package:go_router/go_router.dart';

part 'package:duality/features/auth/presentation/widgets/email_login/mixin/email_login_body_mixin.dart';

class EmailLoginBody extends StatefulWidget {
  const EmailLoginBody({super.key});

  @override
  State<EmailLoginBody> createState() => _EmailLoginBodyState();
}

class _EmailLoginBodyState extends State<EmailLoginBody> with EmailLoginBodyMixin {
  @override
  Widget build(BuildContext context) {
    final AppStylesTheme? styles = context.styles;

    return CustomScrollView(
      slivers: [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(flex: 8),
              Text(
                S.current.signInWelcome,
                textAlign: TextAlign.center,
                style: styles?.displayLarge.copyWith(color: AppColors.white),
              ),
              Text(
                S.current.signInWelcomeSubtitle,
                textAlign: TextAlign.center,
                style: styles?.titleMedium,
              ),
              const SizedBox(height: 8.0),
              const EmailLoginForm(),
              const Spacer(flex: 40),
              const CustomDivider(),
              const Spacer(flex: 40),
              CustomButton(
                onPressed: loginByGoogle,
                icon: SvgPicture.asset(AssetsCatalog.google),
                label: '${S.current.sigInContinue} ${S.current.commonGoogle}',
              ),
              const SizedBox(height: 8.0),
              TextButton(
                onPressed: () => context.pushNamed(AppRoutes.registrationByEmail.name),
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: '${S.current.signInNoAccountPrompt.trimRight()} ',
                      ),
                      TextSpan(
                        text: S.current.signInNoAccountSignUp,
                        style: const TextStyle(color: AppColors.white),
                      ),
                    ],
                  ),
                  textAlign: TextAlign.center,
                  style: styles?.titleMedium.copyWith(color: AppColors.gray),
                ),
              ),
              const Spacer(flex: 21),
            ],
          ),
        ),
      ],
    );
  }
}
