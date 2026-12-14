import 'package:duality/core/errors/failure.dart';
import 'package:duality/features/shared/presentation/widgets/error_alert_dialog.dart';
import 'package:flutter/material.dart';

/// Extension for centralized error display across the app
/// Uses ErrorAlertDialog which appears at top of screen and is not affected by keyboard
extension ErrorDisplayExtension on BuildContext {
  /// Display an error message using the app's standard error dialog
  ///
  /// The dialog appears at the top of the screen and can be dismissed by tapping
  /// or using the close button
  ///
  /// Parameters:
  /// - [message]: The error message to display
  /// - [title]: Optional title for the error (if null, message is used as title)
  void showError(String message, {String? title}) {
    showDialog(
      context: this,
      barrierColor: Colors.transparent,
      builder: (context) => ErrorAlertDialog(
        title: title ?? message,
        text: title != null ? message : null,
      ),
    );
  }

  /// Display an error from a Failure object
  ///
  /// Automatically extracts the localized error message from the Failure
  /// and displays it using the standard error dialog
  ///
  /// Parameters:
  /// - [failure]: The Failure object containing the error information
  void showErrorFromFailure(Failure failure) {
    showError(failure.getMessage(this));
  }
}
