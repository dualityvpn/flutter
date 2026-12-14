import 'package:duality/core/ui/app_gradients.dart';
import 'package:duality/core/ui/assets_catalog.dart';
import 'package:flutter/material.dart';

class ScaffoldBackground extends StatelessWidget {
  final String asset;
  final Widget child;
  final BoxFit? fit;
  final EdgeInsetsGeometry padding;
  final Alignment imageAlignment;

  const ScaffoldBackground({
    super.key,
    required this.child,
    this.asset = AssetsCatalog.background,
    this.fit = BoxFit.cover,
    this.padding = EdgeInsets.zero,
    this.imageAlignment = Alignment.center,
  });

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(gradient: AppGradients.welcomeGradient),
      child: Padding(
        padding: padding,
        child: DecoratedBox(
          decoration: BoxDecoration(
            image: DecorationImage(
              alignment: imageAlignment,
              image: AssetImage(asset),
              fit: fit,
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}
