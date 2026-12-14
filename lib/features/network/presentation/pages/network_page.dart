import 'package:duality/core/extensions/context_extension.dart';
import 'package:duality/core/theme/app_styles_theme.dart';
import 'package:duality/core/theme/app_themes.dart';
import 'package:duality/core/ui/app_colors.dart';
import 'package:duality/features/network/presentation/bloc/network_bloc.dart';
import 'package:duality/features/shared/presentation/widgets/custom_app_bar.dart';
import 'package:duality/features/shared/presentation/widgets/page_body.dart';
import 'package:duality/generated/l10n.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_multi_formatter/formatters/phone_input_formatter.dart';
import 'package:flutter_multi_formatter/widgets/country_flag.dart';

class NetworkPage extends StatelessWidget {
  const NetworkPage({super.key});

  @override
  Widget build(BuildContext context) {
    final NetworkBloc bloc = context.read<NetworkBloc>();
    final AppStylesTheme? styles = context.styles;
    const double flagWidth = 40.0;
    const double flagHeight = 25.0;
    const double flagBorderRadius = 2.0;
    const double borderHeight = 1.0;

    return BlocBuilder<NetworkBloc, NetworkState>(
      builder: (context, state) {
        return Theme(
          data: AppThemes.blackAndWhite,
          child: Scaffold(
            appBar: CustomAppBar(
              title: Text(S.current.networkTitle),
              leadingColor: AppColors.textBlack,
            ),
            body: PageBody(
              isLoading: state.isLoading,
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Flexible(
                            child: Text(
                              S.current.networkRoutingTitle,
                              style: styles?.titleMedium.copyWith(
                                fontWeight: FontWeight.w400,
                                color: AppColors.textBlack,
                              ),
                            ),
                          ),
                          BlocSelector<NetworkBloc, NetworkState, bool>(
                            selector: (state) {
                              return state.excludeVpnTraffic;
                            },
                            builder: (context, enabled) {
                              return CupertinoSwitch(
                                value: enabled,
                                onChanged: !state.settingsEnabled
                                    ? null
                                    : (value) => bloc.add(
                                        const NetworkEvent.switchExcludeVpnTraffic(),
                                      ),
                                activeTrackColor: AppColors.black,
                              );
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 8.0),
                      Padding(
                        padding: const EdgeInsetsDirectional.only(end: 66.0),
                        child: Text(
                          S.current.networkRoutingDescription,
                          style: styles?.bodyMedium.copyWith(
                            color: AppColors.gray,
                          ),
                        ),
                      ),
                      if (state.countryCode?.isNotEmpty ?? false) ...[
                        const SizedBox(height: 12.0),
                        Row(
                          spacing: 12.0,
                          children: [
                            DecoratedBox(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(flagBorderRadius),
                                color: AppColors.lightGray,
                              ),
                              child: SizedBox(
                                width: flagWidth + borderHeight * 2,
                                height: flagHeight + borderHeight * 2,
                                child: Center(
                                  child: CountryFlag(
                                    countryId: state.countryCode!,
                                    width: flagWidth,
                                    height: flagHeight,
                                    borderRadius: flagBorderRadius,
                                  ),
                                ),
                              ),
                            ),
                            Text(
                              PhoneCodes.getPhoneCountryDataByCountryCode(
                                    state.countryCode!,
                                  )?.country ??
                                  '',
                              style: styles?.titleMedium.copyWith(
                                fontWeight: FontWeight.w400,
                                color: AppColors.textBlack,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
