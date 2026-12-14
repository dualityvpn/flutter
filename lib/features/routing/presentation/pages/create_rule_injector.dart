import 'package:duality/core/di/injectable.dart';
import 'package:duality/features/routing/domain/entities/rule_entity.dart';
import 'package:duality/features/routing/presentation/bloc/create_rule/create_rule_bloc.dart';
import 'package:duality/features/routing/presentation/pages/create_rule_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class CreateRuleInjector extends StatelessWidget {
  final RuleEntity? rule;

  const CreateRuleInjector({
    super.key,
    this.rule,
  });

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => getIt.get<CreateRuleBloc>()..add(CreateRuleEvent.init(rule: rule)),
    child: const CreateRulePage(),
  );
}
