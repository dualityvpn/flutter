import 'package:duality/features/shared/presentation/widgets/error_alert_dialog.dart';
import 'package:duality/generated/l10n.dart';
import 'package:flutter/material.dart';

class NoInternetConnection extends StatelessWidget {
  const NoInternetConnection({super.key});

  @override
  Widget build(BuildContext context) => ErrorAlertDialog(
    title: S.current.networkErrorTitle,
    text: S.current.networkErrorNoInternet,
  );
}
