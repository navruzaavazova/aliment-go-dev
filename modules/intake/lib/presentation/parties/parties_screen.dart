import 'package:common_base/bloc.dart';
import 'package:common_base/di.dart';
import 'package:flutter/widgets.dart';
import 'package:intake/di/intake_di_module.dart';
import 'package:intake/presentation/parties/bloc/parties_bloc.dart';
import 'package:intake/presentation/parties/parties_view.dart';
import 'package:intake/router/intake_step_router.dart';

/// Точка входа на S4.1 — единственное место экрана, где трогают
/// DI-контейнер. Скоуп общий с анкетой: его держит `IntakeFlowScreen`.
class PartiesScreen extends StatelessWidget {
  const PartiesScreen({
    required this.router,
    this.module = const IntakeDiModule(),
    super.key,
  });

  final IntakeStepRouter router;
  final IntakeDiModule module;

  @override
  Widget build(BuildContext context) => DiScopeWidget<IntakeDiModule>(
    module: module,
    builder: (context, module) => BlocProvider<PartiesBloc>(
      create: (_) => module.get<PartiesBloc>(),
      child: PartiesView(router: router),
    ),
  );
}
