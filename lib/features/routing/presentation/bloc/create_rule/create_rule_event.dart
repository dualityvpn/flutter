part of 'create_rule_bloc.dart';

@freezed
abstract class CreateRuleEvent with _$CreateRuleEvent {
  const factory CreateRuleEvent.hideInfoCard() = _CreateRuleHideInfoCardEvent;

  const factory CreateRuleEvent.init({RuleEntity? rule}) = _CreateRuleInitEvent;

  const factory CreateRuleEvent.selectServer(RemoteVpnServerEntity server) = _CreateRuleSelectServerEvent;

  const factory CreateRuleEvent.excludeAll() = _CreateRuleExcludeAllEvent;

  const factory CreateRuleEvent.selectBypass(String countryCode) = _CreateRuleSelectBypassEvent;

  const factory CreateRuleEvent.addBypassField() = _CreateRuleAddBypassFieldEvent;

  const factory CreateRuleEvent.saveRule() = _CreateRuleSaveRuleEvent;

  const factory CreateRuleEvent.selectDirectionFrom(String countryCode) = _CreateRuleSelectDirectionFromEvent;

  const factory CreateRuleEvent.selectDirectionTo(String countryCode) = _CreateRuleSelectDirectionToEvent;

  const factory CreateRuleEvent.addDirectionsFields() = _CreateRuleAddDirectionsFieldsEvent;

  const factory CreateRuleEvent.editRule() = _CreateRuleEditRuleEvent;

  const factory CreateRuleEvent.deleteBypass(String countryCode) = _CreateRuleDeleteBypassEvent;

  const factory CreateRuleEvent.deleteDirection({
    required String countryCodeFrom,
    required String countryCodeTo,
  }) = _CreateRuleDeleteDirectionEvent;

  const factory CreateRuleEvent.changeName(String? name) = _CreateRuleChangeNameEvent;

  const factory CreateRuleEvent.changeSelectedDirectionsKey({
    required String oldCountry,
    required String newCountry,
  }) = _CreateRuleChangeSelectedDirectionsKeyEvent;

  const factory CreateRuleEvent.changeSelectedDirectionsValue({
    required String oldCountry,
    required String newCountry,
  }) = _CreateRuleChangeSelectedDirectionsValueEvent;
}
