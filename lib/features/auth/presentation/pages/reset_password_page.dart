import 'package:duality/core/extensions/error_display_extension.dart';
import 'package:duality/features/auth/presentation/bloc/change_password/reset_password_bloc.dart';
import 'package:duality/features/auth/presentation/widgets/reset_password/reset_password_form.dart';
import 'package:duality/features/auth/presentation/widgets/scaffold_background.dart';
import 'package:duality/features/shared/presentation/widgets/custom_app_bar.dart';
import 'package:duality/features/shared/presentation/widgets/page_body.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class ResetPasswordPage extends StatefulWidget {
  const ResetPasswordPage({super.key});

  @override
  State<ResetPasswordPage> createState() => _ResetPasswordPageState();
}

class _ResetPasswordPageState extends State<ResetPasswordPage> {
  @override
  Widget build(BuildContext context) {
    final ResetPasswordBloc bloc = context.read<ResetPasswordBloc>();

    return BlocConsumer<ResetPasswordBloc, ResetPasswordState>(
      listenWhen: (p, c) => !p.showMessage && c.showMessage && c.failure != null,
      listener: (context, state) {
        bloc.add(const ResetPasswordEvent.switchMessage());
        context.showErrorFromFailure(state.failure!);
      },
      builder: (context, state) {
        return GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: () => FocusScope.of(context).unfocus(),
          child: PageBody(
            isLoading: state.isLoading,
            child: Scaffold(
              extendBodyBehindAppBar: true,
              appBar: const CustomAppBar(),
              body: ScaffoldBackground(
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0),
                    child: ResetPasswordForm(mailWasSent: state.mailWasSent),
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
