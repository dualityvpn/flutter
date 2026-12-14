import 'package:duality/core/extensions/context_extension.dart';
import 'package:duality/core/extensions/error_display_extension.dart';
import 'package:duality/core/theme/app_styles_theme.dart';
import 'package:duality/core/theme/app_themes.dart';
import 'package:duality/core/ui/app_colors.dart';
import 'package:duality/features/auth/domain/entities/email_validator.dart';
import 'package:duality/features/auth/presentation/widgets/email_form_field.dart';
import 'package:duality/features/change_email/presentation/bloc/change_email_bloc.dart';
import 'package:duality/features/shared/presentation/widgets/custom_app_bar.dart';
import 'package:duality/features/shared/presentation/widgets/page_body.dart';
import 'package:duality/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

part 'package:duality/features/change_email/presentation/pages/mixin/change_email_mixin.dart';

class ChangeEmailPage extends StatefulWidget {
  const ChangeEmailPage({super.key});

  @override
  State<ChangeEmailPage> createState() => _ChangeEmailPageState();
}

class _ChangeEmailPageState extends State<ChangeEmailPage> with ChangeEmailMixin {
  @override
  Widget build(BuildContext context) {
    final AppStylesTheme? styles = context.styles;
    final TextStyle? style = styles?.titleMedium.copyWith(
      color: AppColors.black,
      fontWeight: FontWeight.normal,
    );

    return BlocConsumer<ChangeEmailBloc, ChangeEmailState>(
      listenWhen: (p, c) => !p.showMessage && c.showMessage && c.failure != null,
      listener: (context, state) {
        _bloc.add(const ChangeEmailEvent.switchMessage());
        context.showErrorFromFailure(state.failure!);
      },
      builder: (context, state) {
        return Theme(
          data: AppThemes.blackAndWhite,
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onTap: () => FocusScope.of(context).unfocus(),
            child: Scaffold(
              appBar: CustomAppBar(
                title: Text(S.current.changeEmailTitle),
                leadingColor: AppColors.textBlack,
              ),
              body: PageBody(
                isLoading: state.isLoading,
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.only(left: 16.0, right: 16.0, top: 16.0),
                    child: Form(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          EmailFormField(
                            hint: S.current.accountYourNewEmail,
                            controller: emailController,
                            focusNode: focusNode,
                            autovalidateMode: autovalidateMode,
                            backgroundColor: AppColors.textFieldGray,
                            style: style,
                          ),
                          const Spacer(),
                          ElevatedButton(
                            onPressed: formIsValid ? changeEmail : null,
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
