import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:duality/core/di/injectable.dart';
import 'package:duality/core/extensions/context_extension.dart';
import 'package:duality/core/services/app_user/app_user.dart';
import 'package:duality/core/services/appsflyer/appsflyer_config.dart';
import 'package:duality/core/services/appsflyer/appsflyer_service.dart';
import 'package:duality/core/theme/app_styles_theme.dart';
import 'package:duality/core/theme/app_themes.dart';
import 'package:duality/core/ui/app_colors.dart';
import 'package:duality/core/ui/assets_catalog.dart';
import 'package:duality/features/auth/presentation/widgets/scaffold_background.dart';
import 'package:duality/features/referral/presentation/bloc/referral_bloc.dart';
import 'package:duality/features/referral/presentation/widgets/recommend_app_card.dart';
import 'package:duality/features/referral/presentation/widgets/referral_item.dart';
import 'package:duality/features/referral/presentation/widgets/text_label.dart';
import 'package:duality/features/shared/presentation/widgets/custom_app_bar.dart';
import 'package:duality/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:path_provider/path_provider.dart';
import 'package:qr/qr.dart';
import 'package:share_plus/share_plus.dart';

part 'package:duality/features/referral/presentation/pages/mixin/referral_page_mixin.dart';

class ReferralPage extends StatefulWidget {
  const ReferralPage({super.key});

  @override
  State<ReferralPage> createState() => _ReferralPageState();
}

class _ReferralPageState extends State<ReferralPage> with ReferralPageMixin {
  @override
  Widget build(BuildContext context) {
    final AppStylesTheme? styles = context.styles;

    return BlocProvider(
      create: (context) => getIt<ReferralBloc>()..add(const ReferralEvent.started()),
      child: Scaffold(
      extendBodyBehindAppBar: true,
      appBar: const CustomAppBar(),
      body: ScaffoldBackground(
        asset: AssetsCatalog.peoples,
        fit: BoxFit.contain,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: CustomScrollView(
              slivers: [
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Column(
              children: [
                const SizedBox(height: 8.0),
                Text(
                  S.current.referralTitle,
                  textAlign: TextAlign.center,
                  style: styles?.displayLarge.copyWith(color: AppColors.white),
                ),
                Text(
                  S.current.referralSubtitle,
                  textAlign: TextAlign.center,
                  style: styles?.titleMedium.copyWith(fontWeight: FontWeight.w400),
                ),
                const SizedBox(height: 4.0),
                const RecommendAppCard(),
                const Spacer(flex: 40),
                TextLabel(text: S.current.referralShareTitle),
                const SizedBox(height: 8.0),
                Row(
                  spacing: 8.0,
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        style: elevatedButtonBlack,
                        onPressed: shareLink,
                        label: Text(S.current.referralShareShareLink),
                        icon: SvgPicture.asset(AssetsCatalog.link),
                        iconAlignment: IconAlignment.end,
                      ),
                    ),
                    Expanded(
                      child: ElevatedButton.icon(
                        style: elevatedButtonBlack,
                        onPressed: shareQr,
                        label: Text(S.current.referralShareShareQR),
                        icon: SvgPicture.asset(AssetsCatalog.qr),
                        iconAlignment: IconAlignment.end,
                      ),
                    ),
                  ],
                ),
                const Spacer(flex: 40),
                TextLabel(text: S.current.referralInvitedTitle),
                const SizedBox(height: 8.0),
                BlocBuilder<ReferralBloc, ReferralState>(
                  builder: (context, state) {
                    if (state.isLoading) {
                      return const Center(
                        child: CircularProgressIndicator(),
                      );
                    }

                    if (state.deferredRewards.isEmpty) {
                      return const SizedBox.shrink();
                    }

                    return Column(
                      children: state.deferredRewards.map((reward) {
                        // Display reward info - using referrerId as identifier
                        // The actual email will come from the API when available
                        final isPending = reward.status.toLowerCase() == 'pending';
                        final isClaimed = reward.claimedAt != null;

                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8.0),
                          child: ReferralItem(
                            email: reward.referrerId, // Using referrerId until we have actual user info
                            value: !isPending && isClaimed,
                          ),
                        );
                      }).toList(),
                    );
                  },
                ),
                const Spacer(),
              ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
    );
  }
}
