import 'package:duality/core/extensions/context_extension.dart';
import 'package:duality/core/theme/app_styles_theme.dart';
import 'package:duality/core/ui/app_colors.dart';
import 'package:duality/features/servers/domain/entities/remote_vpn_server_entity.dart';
import 'package:duality/features/shared/presentation/widgets/custom_radio_button.dart';
import 'package:duality/features/shared/presentation/widgets/text_badge.dart';
import 'package:duality/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_multi_formatter/formatters/phone_input_formatter.dart';
import 'package:flutter_multi_formatter/widgets/country_flag.dart';

class ServerItem extends StatelessWidget {
  final VoidCallback? onPressed;
  final bool isSelected;
  final RemoteVpnServerEntity server;
  final bool showPremiumBadge;

  const ServerItem({
    super.key,
    required this.onPressed,
    required this.isSelected,
    required this.server,
    this.showPremiumBadge = true,
  });

  @override
  Widget build(BuildContext context) {
    final AppStylesTheme? styles = context.styles;

    return GestureDetector(
      onTap: onPressed,
      behavior: HitTestBehavior.translucent,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Row(
                children: [
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 12.0),
                    child: CountryFlag(
                      countryId: server.countryCode,
                      width: 24.0,
                      height: 20.0,
                      borderRadius: 4.0,
                    ),
                  ),
                  Flexible(
                    child: Text(
                      PhoneCodes.getPhoneCountryDataByCountryCode(server.countryCode)?.country ?? '',
                      style: styles?.titleMedium.copyWith(
                        fontWeight: FontWeight.w400,
                        color: AppColors.black,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
            Row(
              spacing: 8.0,
              children: [
                if (server.isPremium && showPremiumBadge) TextBadge(title: S.current.commonPremium),
                CustomRadioButton(isSelected: isSelected),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
