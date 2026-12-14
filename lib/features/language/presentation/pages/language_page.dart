import 'package:duality/core/di/injectable.dart';
import 'package:duality/core/services/app_user/app_user.dart';
import 'package:duality/core/theme/app_themes.dart';
import 'package:duality/core/ui/app_colors.dart';
import 'package:duality/features/application/presentation/bloc/app_bloc.dart';
import 'package:duality/features/language/presentation/bloc/language_bloc.dart';
import 'package:duality/features/language/presentation/widgets/language_item.dart';
import 'package:duality/features/shared/presentation/widgets/custom_app_bar.dart';
import 'package:duality/features/shared/presentation/widgets/premium_bottom_navigation_bar.dart';
import 'package:duality/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class LanguagePage extends StatefulWidget {
  const LanguagePage({super.key});

  @override
  State<LanguagePage> createState() => _LanguagePageState();
}

class _LanguagePageState extends State<LanguagePage> {
  late final AppUser _appUser;

  @override
  void initState() {
    super.initState();
    _appUser = getIt<AppUser>();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<LanguageBloc, LanguageState>(
      builder: (context, state) {
        final Locale currentLocale = Localizations.localeOf(context);
        final AppBloc bloc = context.read<AppBloc>();

        return Theme(
          data: AppThemes.blackAndWhite,
          child: Scaffold(
            appBar: CustomAppBar(
              title: Text(S.current.changeLanguageTitle),
              leadingColor: AppColors.textBlack,
            ),
            body: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: ListView.separated(
                    itemBuilder: (BuildContext context, int index) {
                      final Locale locale = S.delegate.supportedLocales[index];
                      final bool isSelected =
                          currentLocale.languageCode == locale.languageCode;
                      return LanguageItem(
                        onPressed: isSelected
                            ? null
                            : () => bloc.add(AppEvent.changeLocale(locale)),
                        isSelected: isSelected,
                        locale: locale,
                      );
                    },
                    separatorBuilder: (BuildContext context, int index) =>
                        const Divider(
                          height: 1.0,
                          indent: 45.0,
                          endIndent: 16.0,
                        ),
                    itemCount: S.delegate.supportedLocales.length,
                  ),
                ),
              ],
            ),
            bottomNavigationBar: _appUser.isPremium
                ? null
                : const PremiumBottomNavigationBar(),
          ),
        );
      },
    );
  }
}
