import 'package:duality/core/ui/app_colors.dart';
import 'package:duality/features/shared/presentation/widgets/text_badge.dart';
import 'package:duality/generated/l10n.dart';
import 'package:flutter/material.dart';

class ChangeServerButton extends StatelessWidget {
  const ChangeServerButton({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsGeometry.symmetric(vertical: 5.0),
      child: TextBadge(
        // S.of(context) (not S.current): registers a Localizations dependency
        // so this const widget rebuilds when the in-app locale changes.
        title: S.of(context).dashboardButtonTitleChange,
        backgroundColor: AppColors.black30,
      ),
    );
  }
}
