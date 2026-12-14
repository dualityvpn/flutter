import 'package:duality/core/ui/app_colors.dart';
import 'package:flutter/material.dart';

class TrafficProgressIndicator extends StatelessWidget {
  final double percent;

  const TrafficProgressIndicator({
    super.key,
    required this.percent,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(20.0),
            border: Border.all(color: AppColors.white),
          ),
          child: const SizedBox(
            width: double.infinity,
            height: 7.0,
          ),
        ),
        if (percent > 0.0)
          // Fills from the start edge: left to right, right to left in Arabic.
          FractionallySizedBox(
            alignment: AlignmentDirectional.centerStart,
            widthFactor: percent.clamp(0.0, 1.0),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(20.0),
                border: Border.all(color: percent >= 0.9 ? AppColors.red : AppColors.white),
              ),
              child: const SizedBox(height: 7.0),
            ),
          ),
      ],
    );
  }
}
