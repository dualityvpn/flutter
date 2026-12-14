import 'package:duality/core/errors/failure.dart';
import 'package:duality/core/extensions/error_display_extension.dart';
import 'package:duality/core/navigation/app_routes.dart';
import 'package:duality/features/auth/presentation/bloc/registration/registration_bloc.dart';
import 'package:duality/features/auth/presentation/widgets/email_registration/email_registration_body.dart';
import 'package:duality/features/auth/presentation/widgets/scaffold_background.dart';
import 'package:duality/features/shared/presentation/widgets/custom_app_bar.dart';
import 'package:duality/features/shared/presentation/widgets/page_body.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

class EmailRegistrationPage extends StatelessWidget {
  const EmailRegistrationPage({super.key});

  @override
  Widget build(BuildContext context) {
    final RegistrationBloc bloc = context.read<RegistrationBloc>();
    final FocusScopeNode focus = FocusScope.of(context);

    return BlocBuilder<RegistrationBloc, RegistrationState>(
      builder: (context, state) {
        return GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: () => focus.unfocus(),
          child: PageBody(
            isLoading: state.isLoading,
            child: Scaffold(
              extendBodyBehindAppBar: true,
              appBar: const CustomAppBar(),
              body: BlocListener<RegistrationBloc, RegistrationState>(
                listenWhen: (p, c) => !p.showMessage && c.showMessage && c.failure != null,
                listener: (context, state) {
                  bloc.add(const RegistrationEvent.switchMessage());

                  // Check if failure is PolicyNotAcceptedFailure
                  if (state.failure is PolicyNotAcceptedFailure) {
                    // Navigate to policy acceptance page instead of showing error
                    context.pushNamed(AppRoutes.acceptVpnPrivacyPolicy.name);
                  } else {
                    // Show error for all other failures
                    context.showErrorFromFailure(state.failure!);
                  }
                },
                child: const ScaffoldBackground(
                  child: SafeArea(
                    child: EmailRegistrationBody(),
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
