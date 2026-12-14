import 'package:duality/core/navigation/app_routes.dart';
import 'package:duality/core/theme/app_themes.dart';
import 'package:duality/core/ui/app_colors.dart';
import 'package:duality/core/ui/assets_catalog.dart';
import 'package:duality/core/ui/custom_icon.dart';
import 'package:duality/features/routing/presentation/bloc/create_rule/create_rule_bloc.dart';
import 'package:duality/features/routing/presentation/widgets/add_another_button.dart';
import 'package:duality/features/routing/presentation/widgets/country_like_field_widget.dart';
import 'package:duality/features/routing/presentation/widgets/custom_form_label.dart';
import 'package:duality/features/routing/presentation/widgets/rule_hint_card.dart';
import 'package:duality/features/routing/presentation/widgets/select_country_form_field.dart';
import 'package:duality/features/routing/presentation/widgets/select_server_field.dart';
import 'package:duality/features/routing/presentation/widgets/selected_directions.dart';
import 'package:duality/features/servers/domain/entities/remote_vpn_server_entity.dart';
import 'package:duality/features/shared/presentation/widgets/custom_app_bar.dart';
import 'package:duality/features/shared/presentation/widgets/custom_text_form_field.dart';
import 'package:duality/features/shared/presentation/widgets/page_body.dart';
import 'package:duality/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

part 'package:duality/features/routing/presentation/pages/mixin/create_rule_mixin.dart';

class CreateRulePage extends StatefulWidget {
  const CreateRulePage({super.key});

  @override
  State<CreateRulePage> createState() => _CreateRulePageState();
}

class _CreateRulePageState extends State<CreateRulePage> with CreateRuleMixin {
  @override
  Widget build(BuildContext context) {
    return BlocConsumer<CreateRuleBloc, CreateRuleState>(
      listenWhen: listenWhen,
      listener: listener,
      builder: (context, state) {
        controller.text = state.ruleName;
        return GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: () => FocusScope.of(context).unfocus(),
          child: Theme(
            data: AppThemes.blackAndWhite,
            child: PageBody(
              isLoading: state.isLoading,
              child: Scaffold(
                appBar: CustomAppBar(
                  title: Text(S.current.customRoutingTitle),
                  leadingColor: AppColors.textBlack,
                  isSubroute: true,
                ),
                body: SafeArea(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (state.showInfoCard)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 24.0),
                            child: RuleHintCard(onClose: closeInfoCard),
                          ),
                        CustomFormLabel(title: S.current.customRoutingNameTitle),
                        const SizedBox(height: 8.0),
                        CustomTextFormField(
                          hintText: S.current.customRoutingNamePlaceholder,
                          backgroundColor: AppColors.white,
                          onChanged: onChangeName,
                          controller: controller,
                        ),
                        const SizedBox(height: 24.0),
                        CustomFormLabel(
                          title: S.current.customRoutingMainServerTitle,
                          subtitle: S.current.customRoutingMainServerDescription,
                        ),
                        const SizedBox(height: 8.0),
                        SelectServerField(
                          servers: state.servers,
                          selectedValue: state.configEntity?.server,
                          onChanged: selectServer,
                          excludeAll: excludeAll,
                          isExcludeAll: state.configEntity?.routing?.mode.isExclusive ?? false,
                        ),
                        const SizedBox(height: 24.0),
                        if (!(state.configEntity?.routing?.mode.isExclusive ?? false) &&
                            state.configEntity != null) ...[
                          CustomFormLabel(
                            title: S.current.customRoutingBypassTitle,
                            subtitle: S.current.customRoutingBypassDescription,
                          ),
                          const SizedBox(height: 8.0),
                          ...state.configEntity?.routing?.bypasses
                                  .map(
                                    (countryCode) => Padding(
                                      padding: const EdgeInsets.only(bottom: 8.0),
                                      child: CountryLikeFieldWidget(
                                        countryCode: countryCode,
                                        suffixIcon: SizedBox(
                                          width: 50.0,
                                          height: 50.0,
                                          child: IconButton(
                                            onPressed: () => _bloc.add(CreateRuleEvent.deleteBypass(countryCode)),
                                            icon: const Icon(
                                              CustomIcon.delete,
                                              color: AppColors.black,
                                              size: 24.0,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  )
                                  .toList() ??
                              [],
                          if (state.withBypassField)
                            SelectCountryFormField(
                              countries: state.availableBypases,
                              onChanged: (countryCode) => selectBypass(countryCode),
                            ),

                          if (state.allBypases.length != (state.configEntity?.routing?.bypasses.length ?? 0))
                            Align(
                              alignment: AlignmentDirectional.centerStart,
                              child: AddAnotherButton(
                                onPressed:
                                    state.allBypases.length > (state.configEntity?.routing?.bypasses.length ?? 0) &&
                                        !state.withBypassField
                                    ? addBypassField
                                    : null,
                              ),
                            ),
                          const SizedBox(height: 12.0),
                        ],
                        if (state.configEntity != null) ...[
                          CustomFormLabel(
                            title: S.current.customRoutingDirectionTitle,
                            subtitle: S.current.customRoutingDirectionToastDescription,
                          ),
                          const SizedBox(height: 8.0),
                          if (state.selectedDirections?.isNotEmpty ?? false)
                            SelectedDirections(
                              directions: state.selectedDirections!,
                              availableDirections: state.availableDirections,
                              directionsFrom: state.directionsFrom,
                              directionsTo: state.directionsTo,
                              onDelete: deleteDirection,
                              selectDirectionFrom: changeDirectionFrom,
                              selectDirectionTo: changeDirectionTo,
                            ),
                          if (state.withDirectionsFields) ...[
                            SelectCountryFormField(
                              prefixAsset: AssetsCatalog.location,
                              countries: state.availableDirections,
                              onChanged: selectDirectionFrom,
                            ),
                            const SizedBox(height: 12.0),
                            SelectCountryFormField(
                              prefixAsset: AssetsCatalog.cloudDownload,
                              countries: state.directionsTo,
                              hintText: S.current.customRoutingSelectedServer,
                              onChanged: selectDirectionTo,
                            ),
                          ],
                          Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: AddAnotherButton(
                              onPressed:
                                  state.directionsFrom.length > (state.configEntity?.routing?.directions.length ?? 0) &&
                                      !state.withDirectionsFields
                                  ? addDirectionsFields
                                  : null,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                bottomNavigationBar: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.only(
                      left: 16.0,
                      right: 16.0,
                      bottom: 16.0,
                    ),
                    child: ElevatedButton(
                      onPressed: state.isEditing ? editRule : saveRule,
                      child: Text(state.isEditing ? S.current.customRoutingSaveButtonTitle : S.current.customRoutingCreateButtonTitle),
                    ),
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
