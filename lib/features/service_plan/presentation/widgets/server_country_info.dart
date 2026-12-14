import 'package:duality/core/extensions/context_extension.dart';
import 'package:duality/core/navigation/app_routes.dart';
import 'package:duality/core/theme/app_styles_theme.dart';
import 'package:duality/core/ui/app_colors.dart';
import 'package:duality/features/servers/domain/entities/remote_vpn_server_entity.dart';
import 'package:duality/features/service_plan/presentation/widgets/change_server_button.dart';
import 'package:duality/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_multi_formatter/formatters/phone_input_formatter.dart';
import 'package:flutter_multi_formatter/widgets/country_flag.dart';
import 'package:go_router/go_router.dart';

class ServerCountryInfo extends StatelessWidget {
  final RemoteVpnServerEntity? server;
  final String status;

  const ServerCountryInfo({
    super.key,
    required this.server,
    required this.status,
  });

  @override
  Widget build(BuildContext context) {
    final AppStylesTheme? styles = context.styles;

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: () => context.pushNamed(AppRoutes.servers.name),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12.0),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (server != null) ...[
                    CountryFlag(
                      countryId: server!.countryCode,
                      width: 24.0,
                      height: 24.0,
                      borderRadius: 4.0,
                    ),
                    const SizedBox(width: 12.0),
                    Flexible(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            PhoneCodes.getPhoneCountryDataByCountryCode(server!.countryCode)?.country ?? '',
                            style: styles?.titleMedium.copyWith(color: AppColors.white),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            status,
                            style: styles?.bodySmall.copyWith(
                              color: AppColors.gray,
                              fontWeight: FontWeight.w600,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ] else
                    Text(
                      S.current.errorsEmptyServerList,
                      style: styles?.titleMedium.copyWith(color: AppColors.white),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                ],
              ),
            ),
            if (server != null) const ChangeServerButton(),
          ],
        ),
      ),
    );
  }
}
