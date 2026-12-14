import 'package:duality/core/di/injectable.dart';
import 'package:duality/features/auth/presentation/bloc/registration/registration_bloc.dart';
import 'package:duality/features/auth/presentation/pages/email_registration_page.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class EmailRegistrationInjector extends StatelessWidget {
  const EmailRegistrationInjector({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<RegistrationBloc>(),
      child: const EmailRegistrationPage(),
    );
  }
}
