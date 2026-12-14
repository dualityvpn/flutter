import 'package:duality/core/ui/app_colors.dart';
import 'package:duality/core/ui/app_gradients.dart';
import 'package:duality/features/shared/presentation/widgets/custom_app_bar.dart';
import 'package:duality/features/shared/presentation/widgets/custom_loading_indicator.dart';
import 'package:flutter/material.dart';

class InitPage extends StatelessWidget {
  const InitPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      extendBodyBehindAppBar: true,
      appBar: CustomAppBar(),
      body: DecoratedBox(
        decoration: BoxDecoration(gradient: AppGradients.welcomeGradient),
        child: SafeArea(
          child: CustomLoadingIndicator(color: AppColors.white),
        ),
      ),
    );
  }
}
