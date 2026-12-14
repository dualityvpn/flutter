import 'package:duality/core/ui/assets_catalog.dart';
import 'package:duality/features/shared/presentation/widgets/custom_text_form_field.dart';
import 'package:duality/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';

class PasswordFormField extends StatefulWidget {
  final TextEditingController passwordController;
  final TextEditingController? repeatPasswordController;
  final TextInputAction? textInputAction;
  final AutovalidateMode? autovalidateMode;
  final FocusNode? passwordFocusNode;
  final FocusNode? repeatPasswordFocusNode;
  final String? passwordHint;
  final String? repeatPasswordHint;
  final Color? iconColor;
  final Color? backgroundColor;
  final TextStyle? style;
  final String? Function(String?)? validator;

  const PasswordFormField({
    super.key,
    required this.passwordController,
    this.repeatPasswordController,
    this.textInputAction,
    this.autovalidateMode,
    this.passwordFocusNode,
    this.repeatPasswordFocusNode,
    this.passwordHint,
    this.repeatPasswordHint,
    this.iconColor,
    this.backgroundColor,
    this.style,
    this.validator,
  });

  @override
  State<PasswordFormField> createState() => _PasswordFormFieldState();
}

class _PasswordFormFieldState extends State<PasswordFormField> {
  bool obscureText = true;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        CustomTextFormField(
          hint: widget.passwordHint ?? S.current.fieldsPasswordTitle,
          controller: widget.passwordController,
          focusNode: widget.passwordFocusNode,
          textInputAction: widget.repeatPasswordController == null ? widget.textInputAction : TextInputAction.next,
          obscureText: obscureText,
          suffixIcon: ValueListenableBuilder(
            valueListenable: widget.passwordController,
            builder: (BuildContext context, TextEditingValue value, Widget? child) => value.text.isEmpty
                ? const SizedBox()
                : IconButton(
                    onPressed: switchVisibility,
                    icon: SvgPicture.asset(
                      obscureText ? AssetsCatalog.closedEye : AssetsCatalog.eye,
                      colorFilter: widget.iconColor == null
                          ? null
                          : ColorFilter.mode(widget.iconColor!, BlendMode.srcIn),
                    ),
                  ),
          ),
          validator: widget.validator, // PasswordValidator.validatePassword,
          autofillHints: [AutofillHints.password],
          autovalidateMode: widget.autovalidateMode,
          backgroundColor: widget.backgroundColor,
          style: widget.style,
        ),
        if (widget.repeatPasswordController != null) ...[
          const SizedBox(height: 12.0),
          CustomTextFormField(
            hint: widget.repeatPasswordHint ?? S.current.fieldsPasswordConfirmTitle,
            controller: widget.repeatPasswordController,
            focusNode: widget.repeatPasswordFocusNode,
            textInputAction: widget.textInputAction,
            obscureText: obscureText,
            suffixIcon: ValueListenableBuilder(
              valueListenable: widget.repeatPasswordController!,
              builder: (BuildContext context, TextEditingValue value, Widget? child) => value.text.isEmpty
                  ? const SizedBox()
                  : IconButton(
                      onPressed: switchVisibility,
                      icon: SvgPicture.asset(
                        obscureText ? AssetsCatalog.closedEye : AssetsCatalog.eye,
                        colorFilter: widget.iconColor == null
                            ? null
                            : ColorFilter.mode(widget.iconColor!, BlendMode.srcIn),
                      ),
                    ),
            ),
            validator: (value) {
              if (value != widget.passwordController.text) {
                return S.current.fieldsErrorsPasswordPasswordsDontMatch;
              }
              return null;
            },
            autofillHints: [AutofillHints.password],
            autovalidateMode: widget.autovalidateMode,
            backgroundColor: widget.backgroundColor,
            style: widget.style,
          ),
        ],
      ],
    );
  }

  void switchVisibility() {
    obscureText = !obscureText;
    setState(() {});
  }
}
