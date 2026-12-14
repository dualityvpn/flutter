import 'package:duality/core/di/injectable.dart';
import 'package:duality/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:duality/features/profile/presentation/pages/profile_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class ProfileInjector extends StatelessWidget {
  const ProfileInjector({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<ProfileBloc>()..add(const ProfileEvent.load()),
      child: const ProfilePage(),
    );
  }
}
