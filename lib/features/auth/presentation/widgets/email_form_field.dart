import 'package:duality/features/auth/domain/entities/email_validator.dart';
import 'package:duality/features/shared/presentation/widgets/custom_text_form_field.dart';
import 'package:duality/generated/l10n.dart';
import 'package:flutter/material.dart';

class EmailFormField extends StatelessWidget {
  final TextEditingController? controller;
  final TextInputAction? textInputAction;
  final AutovalidateMode? autovalidateMode;
  final FocusNode? focusNode;
  final String? hint;
  final Color? backgroundColor;
  final TextStyle? style;
  final String? Function(String?) validator;

  const EmailFormField({
    super.key,
    this.controller,
    this.textInputAction,
    this.autovalidateMode,
    this.focusNode,
    this.hint,
    this.backgroundColor,
    this.style,
    this.validator = EmailValidator.validateEmail,
  });

  @override
  Widget build(BuildContext context) {
    return CustomTextFormField(
      hint: hint ?? S.current.fieldsEmailTitle,
      controller: controller,
      focusNode: focusNode,
      textInputAction: textInputAction,
      validator: (value) {
        // Trim the value before validation
        final trimmedValue = value?.trim();
        return validator(trimmedValue);
      },
      keyboardType: TextInputType.emailAddress,
      autofillHints: [AutofillHints.email],
      autovalidateMode: autovalidateMode,
      backgroundColor: backgroundColor,
      style: style,
    );
  }
}
