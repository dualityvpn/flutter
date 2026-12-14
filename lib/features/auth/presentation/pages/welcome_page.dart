import 'package:duality/core/extensions/context_extension.dart';
import 'package:duality/core/navigation/app_routes.dart';
import 'package:duality/core/theme/app_styles_theme.dart';
import 'package:duality/core/ui/app_colors.dart';
import 'package:duality/core/ui/assets_catalog.dart';
import 'package:duality/features/auth/presentation/bloc/welcome/welcome_bloc.dart';
import 'package:duality/features/auth/presentation/widgets/login_text_button.dart';
import 'package:duality/features/auth/presentation/widgets/scaffold_background.dart';
import 'package:duality/features/shared/presentation/widgets/custom_app_bar.dart';
import 'package:duality/features/shared/presentation/widgets/custom_button.dart';
import 'package:duality/features/shared/presentation/widgets/page_body.dart';
import 'package:duality/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/svg.dart';
import 'package:go_router/go_router.dart';

class WelcomePage extends StatelessWidget {
  const WelcomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final AppStylesTheme? styles = context.styles;

    return BlocBuilder<WelcomeBloc, WelcomeState>(
      builder: (context, state) {
        final WelcomeBloc bloc = context.read<WelcomeBloc>();

        return PageBody(
          isLoading: state.isLoading,
          child: Scaffold(
            extendBodyBehindAppBar: true,
            appBar: const CustomAppBar(),
            body: ScaffoldBackground(
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  child: CustomScrollView(
                    slivers: [
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Spacer(flex: 8),
                            Text(
                              S.current.signUpWelcome,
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
                            const Spacer(flex: 151),
                            CustomButton(
                              onPressed: () => context.pushNamed(
                                AppRoutes.registrationByEmail.name,
                              ),
                              icon: SvgPicture.asset(
                                AssetsCatalog.mail,
                                width: 24.0,
                                height: 24.0,
                              ),
                              label: S.current.signUpWithEmail,
                            ),
                            const SizedBox(height: 8.0),
                            if (state.supportsGoogleAuthenticate) ...[
                              CustomButton(
                                onPressed: () =>
                                    bloc.add(const WelcomeEvent.googleLogin()),
                                icon: SvgPicture.asset(AssetsCatalog.google),
                                label: S.current.signUpWithGoogle,
                              ),
                              const SizedBox(height: 8.0),
                            ],
                            const LoginTextButton(),
                            const Spacer(flex: 190),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
