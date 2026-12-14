import 'dart:io';

import 'package:duality/core/constants/environment_constants.dart';
import 'package:duality/core/di/injectable.dart';
import 'package:duality/core/navigation/app_routes.dart';
import 'package:duality/core/services/app_review/app_review_service.dart';
import 'package:duality/core/services/app_user/app_user.dart';
import 'package:duality/core/services/subscription/subscription_navigation_service.dart';
import 'package:duality/core/services/system_vpn_settings/system_vpn_settings_service.dart';
import 'package:duality/core/theme/app_themes.dart';
import 'package:duality/core/ui/app_colors.dart';
import 'package:duality/core/ui/assets_catalog.dart';
import 'package:duality/features/routing/data/datasources/local/routing_local_datasource.dart';
import 'package:duality/features/settings/presentation/widgets/kill_switch_settings_item.dart';
import 'package:duality/features/settings/presentation/widgets/settings_item.dart';
import 'package:duality/features/settings/presentation/widgets/settings_title.dart';
import 'package:duality/features/shared/domain/entities/web_view_params.dart';
import 'package:duality/features/shared/presentation/widgets/custom_app_bar.dart';
import 'package:duality/features/shared/presentation/widgets/premium_bottom_navigation_bar.dart';
import 'package:duality/features/shared/presentation/widgets/text_badge.dart';
import 'package:duality/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  late final AppUser _appUser;
  late final RoutingLocalDatasource _routingLocalDatasource;
  late final AppRoutes routingPage;

  @override
  void initState() {
    super.initState();
    _appUser = getIt<AppUser>();
    _routingLocalDatasource = getIt<RoutingLocalDatasource>();
    routingPage = _routingLocalDatasource.firstPage;
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: AppThemes.blackAndWhite,
      child: Scaffold(
        backgroundColor: AppColors.white,
        appBar: CustomAppBar(
          title: Text(S.current.settingsTitle),
          leadingColor: AppColors.textBlack,
        ),
        body: SingleChildScrollView(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.only(
                  left: 16.0,
                  top: 16.0,
                  right: 16.0,
                ),
                child: SettingsTitle(title: S.current.settingsProfileSection),
              ),
              SettingsItem(
                title: S.current.changeLanguageTitle,
                asset: AssetsCatalog.languageCircle,
                onPressed: () => context.pushNamed(AppRoutes.language.name),
              ),
              const Divider(
                height: 1,
                indent: 45.0,
                endIndent: 16.0,
              ),
              SettingsItem(
                title: S.current.settingsSubscriptions,
                asset: AssetsCatalog.wallet,
                onPressed: () => getIt<SubscriptionNavigationService>().navigateToSubscription(context),
              ),
              const Divider(
                height: 1,
                indent: 45.0,
                endIndent: 16.0,
              ),
              SettingsItem(
                title: S.current.codeTitle,
                asset: AssetsCatalog.coupon,
                onPressed: () => context.pushNamed(AppRoutes.enterCode.name),
              ),
              const Divider(
                height: 1,
                indent: 45.0,
                endIndent: 16.0,
              ),
              SettingsItem(
                title: S.current.settingsNotifications,
                asset: AssetsCatalog.bell,
                onPressed: () =>
                    context.pushNamed(AppRoutes.notifications.name),
              ),
              const Divider(
                height: 1,
                indent: 45.0,
                endIndent: 16.0,
              ),
              SettingsItem(
                title: S.current.settingsSelectServer,
                asset: AssetsCatalog.cloudDownload,
                onPressed: () => context.pushNamed(AppRoutes.servers.name),
              ),
              const Divider(
                height: 1,
                indent: 45.0,
                endIndent: 16.0,
              ),
              SettingsItem(
                title: S.current.networkTitle,
                asset: AssetsCatalog.shield,
                onPressed: () => context.pushNamed(AppRoutes.network.name),
              ),
              const Divider(
                height: 1,
                indent: 45.0,
                endIndent: 16.0,
              ),
              if (Platform.isAndroid) ...[
                KillSwitchSettingsItem(
                  onPressed: () => getIt<SystemVpnSettingsService>().openVpnSettings(),
                ),
                const Divider(
                  height: 1,
                  indent: 45.0,
                  endIndent: 16.0,
                ),
              ],
              SettingsItem(
                title: S.current.routingRoutingTitle,
                asset: AssetsCatalog.share,
                onPressed: () => context.pushNamed(routingPage.name),
                badge: TextBadge(
                  title: S.current.settingsNew,
                ),
              ),
              const Divider(
                height: 1,
                indent: 45.0,
                endIndent: 16.0,
              ),
              const SizedBox(height: 32.0),
              Padding(
                padding: const EdgeInsets.only(
                  left: 16.0,
                  top: 16.0,
                  right: 16.0,
                ),
                child: SettingsTitle(title: S.current.settingsAboutSection),
              ),
              SettingsItem(
                title: S.current.settingsPrivacyPolicy,
                asset: AssetsCatalog.document,
                onPressed: () => context.pushNamed(
                  AppRoutes.webview.name,
                  extra: WebViewParams(
                    url: EnvironmentConstants.privacyPolicyUrl,
                    title: S.current.settingsPrivacyPolicy,
                  ),
                ),
              ),
              const Divider(
                height: 1,
                indent: 45.0,
                endIndent: 16.0,
              ),
              SettingsItem(
                title: S.current.settingsTermsOfService,
                asset: AssetsCatalog.document2,
                onPressed: () => context.pushNamed(
                  AppRoutes.webview.name,
                  extra: WebViewParams(
                    url: EnvironmentConstants.termsAndConditionsUrl,
                    title: S.current.settingsTermsOfService,
                  ),
                ),
              ),
              const Divider(
                height: 1,
                indent: 45.0,
                endIndent: 16.0,
              ),
              SettingsItem(
                title: S.current.settingsRateUs,
                asset: AssetsCatalog.star,
                onPressed: () => getIt<AppReviewService>().openStoreListing(),
              ),
              const Divider(
                height: 1,
                indent: 45.0,
                endIndent: 16.0,
              ),
            ],
          ),
        ),
        bottomNavigationBar: _appUser.isPremium
            ? null
            : const PremiumBottomNavigationBar(),
      ),
    );
  }
}
