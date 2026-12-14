import 'package:duality/core/extensions/context_extension.dart';
import 'package:duality/features/shared/presentation/widgets/custom_loading_indicator.dart';
import 'package:flutter/material.dart';

class PageBody extends StatelessWidget {
  final Widget child;
  final bool isLoading;
  final StackFit fit;

  const PageBody({
    super.key,
    required this.child,
    this.isLoading = false,
    this.fit = StackFit.loose,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: fit,
      children: [
        child,
        if (isLoading)
          Container(
            color: context.colors?.loadingOverlay ?? Colors.transparent,
            child: const Center(
              child: CustomLoadingIndicator(),
            ),
          ),
      ],
    );
  }
}
