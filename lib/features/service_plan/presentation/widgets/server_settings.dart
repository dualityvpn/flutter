import 'package:duality/core/enums/vpn_connection_type.dart';
import 'package:duality/core/navigation/app_routes.dart';
import 'package:duality/core/ui/app_colors.dart';
import 'package:duality/features/servers/domain/entities/remote_vpn_server_entity.dart';
import 'package:duality/features/service_plan/presentation/widgets/network_button.dart';
import 'package:duality/features/service_plan/presentation/widgets/routing_button.dart';
import 'package:duality/features/service_plan/presentation/widgets/server_country_info.dart';
import 'package:flutter/material.dart';

class ServerSettings extends StatelessWidget {
  final RemoteVpnServerEntity? server;
  final VpnConnectionType status;
  final AppRoutes routingPage;

  const ServerSettings({
    super.key,
    required this.server,
    required this.status,
    required this.routingPage,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 4.0, horizontal: 16.0),
      decoration: BoxDecoration(
        color: AppColors.grey40,
        borderRadius: BorderRadius.circular(20.0),
      ),
      child: Column(
        children: [
          ServerCountryInfo(
            server: server,
            status: status.status(context),
          ),
          const Divider(height: 1),
          RoutingButton(route: routingPage),
          const Divider(height: 1),
          const NetworkButton(),
        ],
      ),
    );
  }
}
