import 'package:duality/core/extensions/context_extension.dart';
import 'package:duality/core/extensions/duration_extension.dart';
import 'package:duality/core/extensions/num_extension.dart';
import 'package:duality/core/theme/app_styles_theme.dart';
import 'package:duality/core/ui/app_colors.dart';
import 'package:duality/features/service_plan/domain/entities/vpn_connection_entity.dart';
import 'package:duality/features/service_plan/presentation/widgets/text_right_info.dart';
import 'package:duality/generated/l10n.dart';
import 'package:flutter/material.dart';

class TimeAndSpeed extends StatelessWidget {
  final VpnConnectionEntity? vpnConnectionEntity;

  const TimeAndSpeed({
    super.key,
    this.vpnConnectionEntity,
  });

  @override
  Widget build(BuildContext context) {
    final AppStylesTheme? styles = context.styles;
    final S ln = S.current;
    final int ping = vpnConnectionEntity?.ping ?? 0;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Flexible(
          child: Text(
            vpnConnectionEntity?.duration.hms ?? '00:00:00',
            style: styles?.displayLarge.copyWith(
              color: AppColors.white,
              fontSize: 65.0,
              height: 1,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            TextRightInfo(
              value: ln.dashboardConnectedInformationSpeedKbps((vpnConnectionEntity?.speed ?? 0).format()),
              name: ln.dashboardConnectedInformationSpeed,
            ),
            const SizedBox(height: 8.0),
            TextRightInfo(
              value: ln.dashboardConnectedInformationPingMs(ping > 0 ? "$ping" : "${NumX.kNoInfoSymbol}${NumX.kNoInfoSymbol}"),
              name: ln.dashboardConnectedInformationPing,
            ),
          ],
        ),
      ],
    );
  }
}
