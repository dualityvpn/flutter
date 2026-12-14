part of 'package:duality/features/routing/presentation/pages/create_rule_page.dart';

mixin CreateRuleMixin on State<CreateRulePage> {
  late final CreateRuleBloc _bloc;
  late final TextEditingController controller;

  @override
  void initState() {
    super.initState();
    _bloc = context.read<CreateRuleBloc>();
    controller = TextEditingController();
  }

  bool listenWhen(CreateRuleState p, CreateRuleState c) =>
      p.navigateToRuleList != c.navigateToRuleList && c.navigateToRuleList;

  void listener(BuildContext context, CreateRuleState state) {
    if (state.navigateToRuleList) {
      context.goNamed(AppRoutes.rules.name);
    }
  }

  void closeInfoCard() => _bloc.add(const CreateRuleEvent.hideInfoCard());

  void selectServer(RemoteVpnServerEntity server) => _bloc.add(CreateRuleEvent.selectServer(server));

  void excludeAll() => _bloc.add(const CreateRuleEvent.excludeAll());

  void selectBypass(String countryCode) => _bloc.add(CreateRuleEvent.selectBypass(countryCode));

  void addBypassField() => _bloc.add(const CreateRuleEvent.addBypassField());

  void saveRule() => _bloc.add(const CreateRuleEvent.saveRule());

  void editRule() => _bloc.add(const CreateRuleEvent.editRule());

  void selectDirectionFrom(String countryCode) => _bloc.add(CreateRuleEvent.selectDirectionFrom(countryCode));

  void selectDirectionTo(String countryCode) => _bloc.add(CreateRuleEvent.selectDirectionTo(countryCode));

  void addDirectionsFields() => _bloc.add(const CreateRuleEvent.addDirectionsFields());

  void onChangeName(String? name) => _bloc.add(CreateRuleEvent.changeName(name));

  void deleteDirection({
    required String countryCodeFrom,
    required String countryCodeTo,
  }) => _bloc.add(
    CreateRuleEvent.deleteDirection(
      countryCodeFrom: countryCodeFrom,
      countryCodeTo: countryCodeTo,
    ),
  );

  void changeDirectionFrom({
    required String oldCountry,
    required String newCountry,
  }) => _bloc.add(
    CreateRuleEvent.changeSelectedDirectionsKey(
      oldCountry: oldCountry,
      newCountry: newCountry,
    ),
  );

  void changeDirectionTo({
    required String oldCountry,
    required String newCountry,
  }) => _bloc.add(
    CreateRuleEvent.changeSelectedDirectionsValue(
      oldCountry: oldCountry,
      newCountry: newCountry,
    ),
  );
}
