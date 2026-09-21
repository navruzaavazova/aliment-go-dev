import 'package:common_base/bloc.dart';
import 'package:common_base/di.dart';
import 'package:flutter/widgets.dart';
import 'package:intake/di/intake_di_module.dart';
import 'package:intake/presentation/children/bloc/children_bloc.dart';
import 'package:intake/presentation/children/children_view.dart';
import 'package:intake/router/intake_step_router.dart';

/// Точка входа на S4.2 — единственное место экрана, где трогают
/// DI-контейнер. Скоуп общий с анкетой: его держит `IntakeFlowScreen`.
class ChildrenScreen extends StatelessWidget {
  const ChildrenScreen({
    required this.router,
    this.module = const IntakeDiModule(),
    super.key,
  });

  final IntakeStepRouter router;
  final IntakeDiModule module;

  @override
  Widget build(BuildContext context) => DiScopeWidget<IntakeDiModule>(
    module: module,
    builder: (context, module) => BlocProvider<ChildrenBloc>(
      create: (_) => module.get<ChildrenBloc>(),
      child: ChildrenView(router: router),
    ),
  );
}
