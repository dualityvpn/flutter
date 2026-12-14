import 'package:duality/core/ui/app_gradients.dart';
import 'package:flutter/material.dart';

class ScaffoldBackgroundImage extends StatelessWidget {
  final int? flexTop;
  final int? flexBottom;
  final String asset;
  final Color? color;
  final BoxFit fit;

  const ScaffoldBackgroundImage({
    super.key,
    required this.asset,
    this.color,
    this.flexTop,
    this.flexBottom,
    this.fit = BoxFit.cover,
  });

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(gradient: AppGradients.welcomeGradient),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (flexTop != null) Spacer(flex: flexTop!),
          Image.asset(
            asset,
            color: color,
            fit: fit,
          ),
          if (flexBottom != null) Spacer(flex: flexBottom!),
        ],
      ),
    );
  }
}
