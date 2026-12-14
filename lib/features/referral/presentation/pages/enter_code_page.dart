import 'package:duality/core/extensions/context_extension.dart';
import 'package:duality/core/extensions/error_display_extension.dart';
import 'package:duality/core/formatters/date_formatter.dart';
import 'package:duality/core/theme/app_styles_theme.dart';
import 'package:duality/core/theme/app_themes.dart';
import 'package:duality/core/ui/app_colors.dart';
import 'package:duality/features/profile/data/models/user_status.dart';
import 'package:duality/features/referral/domain/entities/redeemed_code_entity.dart';
import 'package:duality/features/referral/presentation/bloc/enter_code/enter_code_bloc.dart';
import 'package:duality/features/shared/presentation/widgets/custom_app_bar.dart';
import 'package:duality/features/shared/presentation/widgets/custom_text_form_field.dart';
import 'package:duality/features/shared/presentation/widgets/page_body.dart';
import 'package:duality/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

part 'package:duality/features/referral/presentation/pages/mixin/enter_code_mixin.dart';

/// The one "Enter a code" field: a voucher key, a referral or a promo code, sent as typed.
class EnterCodePage extends StatefulWidget {
  const EnterCodePage({super.key});

  @override
  State<EnterCodePage> createState() => _EnterCodePageState();
}

class _EnterCodePageState extends State<EnterCodePage> with EnterCodeMixin {
  @override
  Widget build(BuildContext context) {
    final AppStylesTheme? styles = context.styles;
    final TextStyle? style = styles?.titleMedium.copyWith(
      color: AppColors.black,
      fontWeight: FontWeight.normal,
    );
    final TextStyle? descriptionStyle = styles?.bodyMedium.copyWith(
      color: AppColors.gray,
    );
    final TextStyle? resultStyle = styles?.bodyMedium.copyWith(
      color: AppColors.textBlack,
    );

    return BlocConsumer<EnterCodeBloc, EnterCodeState>(
      listenWhen: (p, c) =>
          !p.showMessage && c.showMessage && c.failure != null,
      listener: (context, state) {
        _bloc.add(const EnterCodeEvent.switchMessage());
        context.showErrorFromFailure(state.failure!);
      },
      builder: (context, state) {
        final RedeemedCodeEntity? redeemed = state.redeemed;
        return Theme(
          data: AppThemes.blackAndWhite,
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onTap: () => FocusScope.of(context).unfocus(),
            child: Scaffold(
              appBar: CustomAppBar(
                title: Text(S.current.codeTitle),
                leadingColor: AppColors.textBlack,
              ),
              body: PageBody(
                isLoading: state.isLoading,
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.only(
                      left: 16.0,
                      right: 16.0,
                      top: 16.0,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          S.current.codeDescription,
                          style: descriptionStyle,
                        ),
                        const SizedBox(height: 16.0),
                        CustomTextFormField(
                          hint: S.current.codePlaceholder,
                          controller: codeController,
                          // No autocorrect or suggestions: a code is typed as it is.
                          keyboardType: TextInputType.visiblePassword,
                          textInputAction: TextInputAction.done,
                          backgroundColor: AppColors.textFieldGray,
                          style: style,
                          enabled: !state.isLoading,
                          onChanged: (_) => setState(() {}),
                        ),
                        if (redeemed != null) ...[
                          const SizedBox(height: 16.0),
                          Text(_redeemedMessage(redeemed), style: resultStyle),
                        ],
                        const Spacer(),
                        ElevatedButton(
                          onPressed: codeIsTyped && !state.isLoading
                              ? redeem
                              : null,
                          child: Text(S.current.codeRedeem),
                        ),
                        const SizedBox(height: 16.0),
                      ],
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

  String _redeemedMessage(RedeemedCodeEntity redeemed) => switch (redeemed) {
    VoucherRedeemedEntity(:final accessLevel, :final accessUntil) =>
      S.current.codeVoucherRedeemed(
        switch (accessLevel) {
          AccessLevel.basic =>
            S.current.accountSubscriptionSubscriptionTypeBasic,
          AccessLevel.premium => S.current.commonPremium,
        },
        DateFormatter.format(accessUntil.toLocal()),
      ),
    ReferralAppliedEntity() => S.current.codeReferralApplied,
  };
}
