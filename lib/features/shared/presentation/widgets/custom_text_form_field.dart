import 'dart:ui';

import 'package:duality/core/extensions/context_extension.dart';
import 'package:duality/core/theme/app_styles_theme.dart';
import 'package:duality/core/theme/app_themes.dart';
import 'package:duality/core/ui/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class CustomTextFormField extends StatefulWidget {
  final String? hint;
  final TextEditingController? controller;
  final String? initialValue;
  final FocusNode? focusNode;
  final String? forceErrorText;
  final TextInputType? keyboardType;
  final TextCapitalization textCapitalization;
  final TextInputAction? textInputAction;
  final bool autofocus;
  final bool readOnly;
  final bool obscureText;
  final Widget? prefixIcon;
  final Widget? suffixIcon;
  final String? Function(String?)? validator;
  final List<TextInputFormatter>? inputFormatters;
  final bool? enabled;
  final void Function(String)? onChanged;
  final Iterable<String>? autofillHints;
  final AutovalidateMode? autovalidateMode;
  final BoxConstraints? prefixIconConstraints;
  final BoxConstraints? suffixIconConstraints;
  final String? hintText;
  final Color? backgroundColor;
  final TextStyle? style;

  const CustomTextFormField({
    super.key,
    this.hint,
    this.controller,
    this.initialValue,
    this.focusNode,
    this.forceErrorText,
    this.keyboardType,
    this.textCapitalization = TextCapitalization.none,
    this.textInputAction,
    this.autofocus = false,
    this.readOnly = false,
    this.obscureText = false,
    this.prefixIcon,
    this.suffixIcon,
    this.validator,
    this.inputFormatters,
    this.enabled,
    this.onChanged,
    this.autofillHints,
    this.autovalidateMode,
    this.prefixIconConstraints,
    this.suffixIconConstraints,
    this.hintText,
    this.backgroundColor,
    this.style,
  });

  @override
  State<CustomTextFormField> createState() => _CustomTextFormFieldState();
}

class _CustomTextFormFieldState extends State<CustomTextFormField> {
  final ValueNotifier<bool> hasFocus = ValueNotifier(false);
  TextEditingController? _controller;

  bool hasValue = false;
  TextEditingController get controller => widget.controller ?? _controller!;

  @override
  void initState() {
    super.initState();
    if (widget.controller == null) {
      _controller = TextEditingController();
    }
    hasValue = controller.text.isNotEmpty;
  }

  @override
  Widget build(BuildContext context) {
    final AppStylesTheme? styles = context.styles;

    return Stack(
      children: [
        ValueListenableBuilder(
          valueListenable: hasFocus,
          builder: (BuildContext context, bool value, Widget? child) => value || hasValue
              ? ClipRRect(
                  borderRadius: BorderRadiusGeometry.circular(AppThemes.borderRadiusValue),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(
                      sigmaX: 14,
                      sigmaY: 14,
                    ),
                    child: Container(
                      height: 50.0,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: widget.backgroundColor ?? AppColors.elevatedButtonColor,
                        borderRadius: BorderRadius.circular(AppThemes.borderRadiusValue),
                      ),
                    ),
                  ),
                )
              : const SizedBox(),
        ),
        Focus(
          child: TextFormField(
            style: widget.style ?? styles?.input,
            controller: controller,
            initialValue: widget.initialValue,
            focusNode: widget.focusNode,
            forceErrorText: widget.forceErrorText,
            keyboardType: widget.keyboardType,
            textCapitalization: widget.textCapitalization,
            textInputAction: widget.textInputAction,
            autofocus: widget.autofocus,
            readOnly: widget.readOnly,
            obscureText: widget.obscureText,
            validator: widget.validator,
            inputFormatters: widget.inputFormatters,
            enabled: widget.enabled,
            autofillHints: widget.autofillHints,
            decoration: InputDecoration(
              prefixIcon: widget.prefixIcon,
              suffixIcon: widget.suffixIcon,
              prefixIconConstraints: widget.prefixIconConstraints,
              suffixIconConstraints: widget.suffixIconConstraints,
              hint: widget.hint?.isEmpty ?? true
                  ? null
                  : Text(
                      widget.hint!,
                      style: styles?.titleMedium.copyWith(
                        color: AppColors.gray,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
              hintText: widget.hintText,
            ),
            onChanged: onChanged,
            autovalidateMode: widget.autovalidateMode,
          ),
          onFocusChange: (v) {
            hasFocus.value = v;
          },
        ),
      ],
    );
  }

  void onChanged(String value) {
    widget.onChanged?.call(value);
    if (value.isEmpty && hasValue) {
      hasValue = false;
      setState(() {});
      return;
    }
    if (value.isNotEmpty && !hasValue) {
      hasValue = true;
      setState(() {});
    }
  }
}
