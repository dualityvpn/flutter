import 'package:duality/core/extensions/context_extension.dart';
import 'package:duality/core/theme/app_styles_theme.dart';
import 'package:duality/core/theme/app_themes.dart';
import 'package:duality/core/ui/app_colors.dart';
import 'package:duality/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class DeleteAccountDialog extends StatelessWidget {
  const DeleteAccountDialog({super.key});

  @override
  Widget build(BuildContext context) {
    final AppStylesTheme? styles = context.styles;

    return Theme(
      data: AppThemes.blackAndWhite,
      child: AlertDialog(
        contentPadding: const EdgeInsets.all(16),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(S.current.accountDeleteAccount),
            const SizedBox(height: 4.0),
            Text(
              S.current.accountDeleteAlertDescription,
              style: styles?.bodySmall.copyWith(color: AppColors.black),
            ),
            const SizedBox(height: 16.0),
            ElevatedButton(
              style: whiteBorderedElevatedButton,
              onPressed: () => context.pop(false),
              child: Text(S.current.commonCancel),
            ),
            const SizedBox(height: 8.0),
            ElevatedButton(
              style: blueElevatedButton,
              onPressed: () => context.pop(true),
              child: Text(S.current.commonDelete),
            ),
          ],
        ),
      ),
    );
  }
}
