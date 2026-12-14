import 'package:duality/core/extensions/error_display_extension.dart';
import 'package:duality/features/auth/presentation/bloc/login_by_email/login_by_email_bloc.dart';
import 'package:duality/features/auth/presentation/widgets/email_login/email_login_body.dart';
import 'package:duality/features/auth/presentation/widgets/scaffold_background.dart';
import 'package:duality/features/shared/presentation/widgets/custom_app_bar.dart';
import 'package:duality/features/shared/presentation/widgets/page_body.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class WelcomeBackPage extends StatelessWidget {
  const WelcomeBackPage({super.key});

  @override
  Widget build(BuildContext context) {
    final LoginByEmailBloc bloc = context.read<LoginByEmailBloc>();

    return BlocConsumer<LoginByEmailBloc, LoginByEmailState>(
      listenWhen: (p, c) => !p.showMessage && c.showMessage && c.failure != null,
      listener: (context, state) {
        bloc.add(const LoginByEmailEvent.switchMessage());
        context.showErrorFromFailure(state.failure!);
      },
      builder: (context, state) => GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () => FocusScope.of(context).unfocus(),
        child: PageBody(
          isLoading: state.isLoading,
          child: const Scaffold(
            extendBodyBehindAppBar: true,
            appBar: CustomAppBar(),
            body: ScaffoldBackground(
              child: SafeArea(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16.0),
                  child: EmailLoginBody(),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
