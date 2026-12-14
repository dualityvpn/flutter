import 'package:duality/core/extensions/context_extension.dart';
import 'package:duality/core/theme/app_styles_theme.dart';
import 'package:duality/core/ui/app_colors.dart';
import 'package:duality/core/ui/assets_catalog.dart';
import 'package:duality/features/servers/domain/entities/remote_vpn_server_entity.dart';
import 'package:duality/features/servers/presentation/widgets/servers_list_view.dart';
import 'package:duality/features/shared/presentation/widgets/custom_text_form_field.dart';
import 'package:duality/features/shared/presentation/widgets/decorated_bottom_sheet.dart';
import 'package:duality/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_multi_formatter/flutter_multi_formatter.dart';
import 'package:flutter_multi_formatter/widgets/country_flag.dart';
import 'package:flutter_svg/flutter_svg.dart';

part 'package:duality/features/routing/presentation/widgets/mixin/select_server_field_mixin.dart';

class SelectServerField extends StatefulWidget {
  final List<RemoteVpnServerEntity> servers;
  final String? prefixAsset;
  final RemoteVpnServerEntity? selectedValue;
  final void Function(RemoteVpnServerEntity)? onChanged;
  final VoidCallback excludeAll;
  final bool isExcludeAll;

  const SelectServerField({
    required this.servers,
    super.key,
    this.prefixAsset,
    this.selectedValue,
    this.onChanged,
    required this.excludeAll,
    required this.isExcludeAll,
  });

  @override
  State<SelectServerField> createState() => _SelectServerFieldState();
}

class _SelectServerFieldState extends State<SelectServerField> with SelectServerFieldMixin {
  @override
  Widget build(BuildContext context) {
    final AppStylesTheme? styles = context.styles;
    final bool withPrefix =
        widget.selectedValue?.countryCode != null || widget.prefixAsset != null || widget.isExcludeAll;
    controller.text = widget.isExcludeAll
        ? S.current.customRoutingMainServerExcludeAllTitle
        : widget.selectedValue == null
        ? ''
        : PhoneCodes.getPhoneCountryDataByCountryCode(widget.selectedValue!.countryCode)?.country ?? '';

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: _showServerModalBottomSheet,
      child: CustomTextFormField(
        controller: controller,
        enabled: false,
        style: styles?.titleMedium.copyWith(
          color: AppColors.black,
          fontWeight: FontWeight.normal,
        ),
        hintText: S.current.customRoutingSelectedCountry,
        prefixIcon: !withPrefix
            ? null
            : SizedBox(
                width: 50.0,
                child: Center(
                  child: widget.prefixAsset != null || widget.isExcludeAll
                      ? SvgPicture.asset(
                          alignment: Alignment.center,
                          widget.isExcludeAll ? AssetsCatalog.exclude : widget.prefixAsset!,
                          colorFilter: const ColorFilter.mode(AppColors.gray, BlendMode.srcIn),
                        )
                      : widget.selectedValue?.countryCode != null
                      ? CountryFlag(
                          countryId: widget.selectedValue!.countryCode,
                          width: 24.0,
                          height: 20.0,
                          borderRadius: 4.0,
                        )
                      : null,
                ),
              ),
        suffixIcon: SizedBox(
          width: 50.0,
          child: Center(
            child: SvgPicture.asset(
              alignment: Alignment.center,
              AssetsCatalog.arrowDown,
              colorFilter: const ColorFilter.mode(AppColors.gray, BlendMode.srcIn),
            ),
          ),
        ),
        suffixIconConstraints: const BoxConstraints(maxWidth: 50.0),
      ),
    );
  }
}
