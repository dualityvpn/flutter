import 'package:duality/core/extensions/context_extension.dart';
import 'package:duality/core/extensions/error_display_extension.dart';
import 'package:duality/core/theme/app_styles_theme.dart';
import 'package:duality/core/theme/app_themes.dart';
import 'package:duality/core/ui/app_colors.dart';
import 'package:duality/features/auth/domain/entities/password_validator.dart';
import 'package:duality/features/auth/presentation/widgets/password_form_field.dart';
import 'package:duality/features/change_password/presentation/bloc/change_password_bloc.dart';
import 'package:duality/features/profile/data/models/change_password_model.dart';
import 'package:duality/features/shared/presentation/widgets/custom_app_bar.dart';
import 'package:duality/features/shared/presentation/widgets/page_body.dart';
import 'package:duality/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

part 'package:duality/features/change_password/presentation/pages/mixin/change_password_mixin.dart';

class ChangePasswordPage extends StatefulWidget {
  const ChangePasswordPage({super.key});

  @override
  State<ChangePasswordPage> createState() => _ChangePasswordPageState();
}

class _ChangePasswordPageState extends State<ChangePasswordPage> with ChangePasswordMixin {
  @override
  Widget build(BuildContext context) {
    final AppStylesTheme? styles = context.styles;
    final TextStyle? style = styles?.titleMedium.copyWith(
      color: AppColors.black,
      fontWeight: FontWeight.normal,
    );

    return BlocConsumer<ChangePasswordBloc, ChangePasswordState>(
      listenWhen: (p, c) => !p.showMessage && c.showMessage && c.failure != null,
      listener: (context, state) {
        _bloc.add(const ChangePasswordEvent.switchMessage());
        context.showErrorFromFailure(state.failure!);
      },
      builder: (context, state) {
        return Theme(
          data: AppThemes.blackAndWhite,
          child: GestureDetector(
            onTap: () => FocusScope.of(context).unfocus(),
            behavior: HitTestBehavior.translucent,
            child: Scaffold(
              appBar: CustomAppBar(
                title: Text(S.current.changePasswordTitle),
                leadingColor: AppColors.black,
              ),
              body: PageBody(
                isLoading: state.isLoading,
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.only(left: 16.0, right: 16.0, top: 16.0),
                    child: Form(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          PasswordFormField(
                            passwordController: controller,
                            passwordHint: S.current.accountYourCurrentPassword,
                            iconColor: AppColors.black,
                            backgroundColor: AppColors.textFieldGray,
                            style: style,
                            passwordFocusNode: focusNode,
                            autovalidateMode: autovalidateMode,
                          ),
                          const SizedBox(height: 12.0),
                          PasswordFormField(
                            passwordController: passwordController,
                            repeatPasswordController: repeatPasswordController,
                            passwordHint: S.current.changePasswordNewPassword,
                            repeatPasswordHint: S.current.changePasswordRepeatPassword,
                            iconColor: AppColors.black,
                            backgroundColor: AppColors.textFieldGray,
                            style: style,
                            passwordFocusNode: passwordFocusNode,
                            repeatPasswordFocusNode: repeatPasswordFocusNode,
                            autovalidateMode: autovalidateMode ?? AutovalidateMode.onUserInteraction,
                            validator: PasswordValidator.validatePassword,
                          ),
                          const Spacer(),
                          ElevatedButton(
                            onPressed: formIsValid ? changePassword : null,
                            child: Text(S.current.commonUpdate),
                          ),
                          const SizedBox(height: 16.0),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
