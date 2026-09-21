import 'package:common_base/bloc.dart';
import 'package:common_base/di.dart';
import 'package:flutter/widgets.dart';
import 'package:intake/di/intake_di_module.dart';
import 'package:intake/presentation/submissions/bloc/submissions_bloc.dart';
import 'package:intake/presentation/submissions/submissions_view.dart';
import 'package:intake/router/intake_step_router.dart';

/// Точка входа на S4.5 — единственное место экрана, где трогают
/// DI-контейнер. Скоуп общий с анкетой: его держит `IntakeFlowScreen`.
class SubmissionsScreen extends StatelessWidget {
  const SubmissionsScreen({
    required this.router,
    this.module = const IntakeDiModule(),
    super.key,
  });

  final IntakeStepRouter router;
  final IntakeDiModule module;

  @override
  Widget build(BuildContext context) => DiScopeWidget<IntakeDiModule>(
    module: module,
    builder: (context, module) => BlocProvider<SubmissionsBloc>(
      create: (_) => module.get<SubmissionsBloc>(),
      child: SubmissionsView(router: router),
    ),
  );
}
