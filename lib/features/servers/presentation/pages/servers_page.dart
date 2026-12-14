import 'package:duality/core/di/injectable.dart';
import 'package:duality/core/services/app_user/app_user.dart';
import 'package:duality/core/services/subscription/subscription_navigation_service.dart';
import 'package:duality/core/theme/app_themes.dart';
import 'package:duality/core/ui/app_colors.dart';
import 'package:duality/features/routing/domain/entities/rule_entity.dart';
import 'package:duality/features/servers/domain/entities/remote_vpn_server_entity.dart';
import 'package:duality/features/servers/presentation/bloc/servers_bloc.dart';
import 'package:duality/features/servers/presentation/widgets/rule_item.dart';
import 'package:duality/features/servers/presentation/widgets/server_item.dart';
import 'package:duality/features/shared/presentation/widgets/custom_app_bar.dart';
import 'package:duality/features/shared/presentation/widgets/custom_loading_indicator.dart';
import 'package:duality/features/shared/presentation/widgets/premium_bottom_navigation_bar.dart';
import 'package:duality/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class ServersPage extends StatefulWidget {
  const ServersPage({super.key});

  @override
  State<ServersPage> createState() => _ServersPageState();
}

class _ServersPageState extends State<ServersPage> {
  late final ServersBloc _bloc;
  late final AppUser _appUser;
  @override
  void initState() {
    super.initState();
    _bloc = context.read<ServersBloc>();
    _appUser = getIt<AppUser>();
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<ServersBloc, ServersState>(
    builder: (context, state) {
      return Theme(
        data: AppThemes.blackAndWhite,
        child: Scaffold(
          appBar: CustomAppBar(
            title: Text(S.current.settingsSelectServer),
            leadingColor: AppColors.textBlack,
          ),
          body: state.isLoading
              ? const CustomLoadingIndicator()
              : CustomScrollView(
                  slivers: [
                    if (state.rules.isNotEmpty) ...[
                      SliverList.separated(
                        itemBuilder: (context, index) {
                          final RuleEntity rule = state.rules[index];

                          return RuleItem(
                            onPressed: !state.editable ? null : () => _onSelectRule(rule),
                            isSelected: state.selectedRule?.index == rule.index,
                            rule: rule,
                          );
                        },
                        separatorBuilder: (context, index) => const Divider(
                          height: 1.0,
                          indent: 45.0,
                          endIndent: 16.0,
                        ),
                        itemCount: state.rules.length,
                      ),
                      const SliverToBoxAdapter(
                        child: Divider(
                          height: 1.0,
                          indent: 45.0,
                          endIndent: 16.0,
                        ),
                      ),
                    ],
                    if (state.servers.isNotEmpty)
                      SliverList.separated(
                        itemBuilder: (context, index) {
                          final RemoteVpnServerEntity server = state.servers[index];

                          return ServerItem(
                            server: server,
                            isSelected: server.id == state.selectedServer?.id,
                            onPressed: !state.editable ? null : () => _onSelectServer(server),
                            showPremiumBadge: !_appUser.isPremium,
                          );
                        },
                        separatorBuilder: (context, index) => const Divider(
                          height: 1.0,
                          indent: 45.0,
                          endIndent: 16.0,
                        ),
                        itemCount: state.servers.length,
                      ),
                  ],
                ),
          bottomNavigationBar: !_appUser.isPremium ? const PremiumBottomNavigationBar() : null,
        ),
      );
    },
  );

  void _onSelectRule(RuleEntity rule) {
    if (rule.server.isPremium && !_appUser.isPremium) {
      getIt<SubscriptionNavigationService>().navigateToSubscription(context);
    } else {
      _bloc.add(ServersEvent.selectRule(rule));
    }
  }

  void _onSelectServer(RemoteVpnServerEntity server) {
    if (server.isPremium && !_appUser.isPremium) {
      getIt<SubscriptionNavigationService>().navigateToSubscription(context);
    } else {
      _bloc.add(ServersEvent.selectServer(server));
    }
  }
}
