import 'package:duality/core/enums/storage_units.dart';
import 'package:duality/core/errors/failure.dart';
import 'package:duality/core/extensions/context_extension.dart';
import 'package:duality/core/navigation/app_routes.dart';
import 'package:duality/core/theme/app_styles_theme.dart';
import 'package:duality/core/ui/app_colors.dart';
import 'package:duality/core/ui/assets_catalog.dart';
import 'package:duality/features/profile/domain/entities/limits_entity.dart';
import 'package:duality/features/profile/domain/entities/profile_entity.dart';
import 'package:duality/features/profile/domain/entities/subscription_type_entity.dart';
import 'package:duality/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:duality/features/profile/presentation/widgets/delete_account_dialog.dart';
import 'package:duality/features/profile/presentation/widgets/remaining_text_widget.dart';
import 'package:duality/features/profile/presentation/widgets/subscription_card.dart';
import 'package:duality/features/settings/presentation/widgets/settings_item.dart';
import 'package:duality/features/shared/presentation/widgets/page_body.dart';
import 'package:duality/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

class AccountState extends StatelessWidget {
  final Failure? failure;
  final ProfileEntity? profile;
  final bool isLoading;
  final bool showMessage;
  final String? subscriptionName;
  final LimitsEntity? limits;
  final SubscriptionType? subscriptionType;

  const AccountState({
    super.key,
    required this.failure,
    required this.profile,
    required this.isLoading,
    required this.showMessage,
    required this.subscriptionName,
    required this.limits,
    this.subscriptionType,
  });

  @override
  Widget build(BuildContext context) {
    const double horizontalPaddingValue = 16.0;
    final AppStylesTheme? styles = context.styles;
    final ProfileBloc bloc = context.read<ProfileBloc>();
    final double? maxUsage = limits?.limits.maxUsageInGb;
    final double currentUsage = limits?.limits.currentUsageInGb ?? 0;
    final double? remains = maxUsage != null && maxUsage > currentUsage ? maxUsage - currentUsage : null;
    final bool notShowRemaining = maxUsage == null || !(profile?.isVerified ?? false);

    return PageBody(
      isLoading: isLoading,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (profile?.email.isNotEmpty ?? false)
            Padding(
              padding: const EdgeInsets.all(horizontalPaddingValue),
              child: Text(
                profile!.email,
                style: styles?.titleLarge.copyWith(
                  fontSize: 20,
                  height: 1.2,
                  color: AppColors.textBlack,
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: horizontalPaddingValue,
            ),
            child: SubscriptionCard(
              isVerified: profile?.isVerified ?? false,
              isPremium: profile?.status.isPremium ?? true,
              subscriptionPlan: _getSubscriptionPlanName(context),
              subscriptionTitle: _getSubscriptionTitle(context),
              subscriptionType: subscriptionType,
              // Using activeUntil from profile instead of null
              activeUntil: profile?.status.activeUntil,
              nextReset: limits?.limits.nextReset,
              remaining: () {
                if (notShowRemaining) return null;
                final remainsValue = remains;
                final maxUsageValue = maxUsage;
                if (remainsValue == null || maxUsageValue == null) return null;
                return RemainingTextWidget(
                  remains: remainsValue,
                  maxUsage: maxUsageValue,
                  units: StorageUnits.gb.units(context),
                );
              }(),
            ),
          ),
          const SizedBox(height: 6.0),
          SettingsItem(
            title: S.current.changeEmailTitle,
            asset: AssetsCatalog.languageCircle,
            onPressed: () => context.pushNamed(AppRoutes.changeEmail.name),
          ),
          const Divider(
            height: 1.0,
            indent: 45.0,
            endIndent: 16.0,
          ),
          SettingsItem(
            title: S.current.changePasswordTitle,
            asset: AssetsCatalog.lock,
            onPressed: () => context.pushNamed(AppRoutes.changePassword.name),
          ),
          const Divider(
            height: 1.0,
            indent: 45.0,
            endIndent: 16.0,
          ),
          SettingsItem(
            title: S.current.accountDeleteAccount,
            asset: AssetsCatalog.trashBox,
            onPressed: () async {
              final bool shouldDelete =
                  (await showDialog<bool?>(
                    context: context,
                    builder: (context) => const DeleteAccountDialog(),
                  ) ??
                  false);
              if (shouldDelete) {
                bloc.add(const ProfileEvent.delete());
              }
            },
          ),
          const Divider(
            height: 1.0,
            indent: 45.0,
            endIndent: 16.0,
          ),
          const Spacer(),
          Padding(
            padding: const EdgeInsets.only(
              left: horizontalPaddingValue,
              right: horizontalPaddingValue,
              bottom: horizontalPaddingValue,
            ),
            child: ElevatedButton(
              onPressed: () => bloc.add(const ProfileEvent.logout()),
              child: Text(S.current.accountLogoutAlertButtonsLogout),
            ),
          ),
        ],
      ),
    );
  }

  String _getSubscriptionPlanName(BuildContext context) {
    return subscriptionType?.typeTitle(context) ?? subscriptionName ?? S.of(context).accountSubscriptionSubscriptionTypeFree;
  }

  String _getSubscriptionTitle(BuildContext context) {
    return subscriptionType?.typeDescription(context) ?? S.of(context).accountSubscriptionDescriptionSubscriptionPlan;
  }
}
