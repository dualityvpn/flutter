import 'package:duality/core/extensions/context_extension.dart';
import 'package:duality/core/ui/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';

class CustomLoadingIndicator extends StatelessWidget {
  final Color? color;

  const CustomLoadingIndicator({
    super.key,
    this.color,
  });

  @override
  Widget build(BuildContext context) =>
      SpinKitSpinningLines(color: color ?? context.colors?.loadingIndicator ?? AppColors.black);
}
