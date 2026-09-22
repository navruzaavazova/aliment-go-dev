import 'package:common_base/bloc.dart';
import 'package:common_base/di.dart';
import 'package:flutter/widgets.dart';
import 'package:situation/di/situation_di_module.dart';
import 'package:situation/presentation/bloc/situation_bloc.dart';
import 'package:situation/presentation/situation_args.dart';
import 'package:situation/presentation/situation_view.dart';
import 'package:situation/router/situation_router.dart';

/// Точка входа на S5 — единственное место экрана, где трогают DI-контейнер.
class SituationScreen extends StatelessWidget {
  const SituationScreen({
    required this.args,
    required this.router,
    this.module = const SituationDiModule(),
    super.key,
  });

  final SituationArgs args;
  final SituationRouter router;
  final SituationDiModule module;

  @override
  Widget build(BuildContext context) => DiScopeWidget<SituationDiModule>(
    module: module,
    builder: (context, module) => BlocProvider<SituationBloc>(
      create: (_) =>
          module.get<SituationBloc>(param1: args)
            ..add(const SituationStartedEvent()),
      child: SituationView(caseTitle: args.caseTitle, router: router),
    ),
  );
}
