import 'package:duality/core/extensions/error_display_extension.dart';
import 'package:duality/core/theme/app_themes.dart';
import 'package:duality/core/ui/app_colors.dart';
import 'package:duality/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:duality/features/profile/presentation/widgets/account_state.dart';
import 'package:duality/features/shared/presentation/widgets/custom_app_bar.dart';
import 'package:duality/features/shared/presentation/widgets/custom_loading_indicator.dart';
import 'package:duality/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: AppThemes.blackAndWhite,
      child: BlocConsumer<ProfileBloc, ProfileState>(
        listenWhen: (p, c) => c is Account && c.failure != null && c.showMessage,
        listener: (context, state) {
          if (state case Account(:final failure?)) {
            context.showErrorFromFailure(failure);
          }
        },
        builder: (context, state) {
          return Scaffold(
            appBar: CustomAppBar(
              title: Text(S.of(context).accountTitle),
              leadingColor: AppColors.textBlack,
            ),
            body: SafeArea(
              child: switch (state) {
                Initial() => const Center(
                  child: CustomLoadingIndicator(),
                ),
                Account(
                  profile: final profile,
                  failure: final failure,
                  isLoading: final isLoading,
                  showMessage: final showMessage,
                  subscriptionName: final subscriptionName,
                  subscriptionType: final subscriptionType,
                  limits: final limits,
                ) =>
                  AccountState(
                    failure: failure,
                    profile: profile,
                    isLoading: isLoading,
                    showMessage: showMessage,
                    subscriptionName: subscriptionName,
                    subscriptionType: subscriptionType,
                    limits: limits,
                  ),
              },
            ),
          );
        },
      ),
    );
  }
}
