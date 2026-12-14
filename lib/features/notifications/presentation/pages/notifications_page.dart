import 'package:duality/core/extensions/context_extension.dart';
import 'package:duality/core/theme/app_styles_theme.dart';
import 'package:duality/core/theme/app_themes.dart';
import 'package:duality/core/ui/app_colors.dart';
import 'package:duality/features/notifications/presentation/bloc/notifications_bloc.dart';
import 'package:duality/features/shared/presentation/widgets/custom_app_bar.dart';
import 'package:duality/generated/l10n.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class NotificationsPage extends StatelessWidget {
  const NotificationsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final NotificationsBloc bloc = context.read<NotificationsBloc>();
    final AppStylesTheme? styles = context.styles;

    return Theme(
      data: AppThemes.blackAndWhite,
      child: Scaffold(
        appBar: CustomAppBar(
          title: Text(S.current.settingsNotifications),
          leadingColor: AppColors.textBlack,
        ),
        body: SafeArea(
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
                        S.current.notificationSwitchTitle,
                        style: styles?.titleMedium.copyWith(
                          fontWeight: FontWeight.w400,
                          color: AppColors.textBlack,
                        ),
                      ),
                    ),
                    BlocSelector<NotificationsBloc, NotificationsState, bool>(
                      selector: (state) {
                        return state.enabled;
                      },
                      builder: (context, enabled) {
                        return CupertinoSwitch(
                          value: enabled,
                          onChanged: (value) => bloc.add(const NotificationsEvent.switcNotification()),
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
                    S.current.notificationSwitchDescription,
                    style: styles?.bodyMedium.copyWith(color: AppColors.gray),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
