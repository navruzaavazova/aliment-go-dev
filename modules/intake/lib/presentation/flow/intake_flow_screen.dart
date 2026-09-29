import 'package:common_base/bloc.dart';
import 'package:common_base/di.dart';
import 'package:flutter/widgets.dart';
import 'package:intake/di/intake_di_module.dart';
import 'package:intake/presentation/flow/bloc/intake_flow_bloc.dart';
import 'package:intake/presentation/flow/intake_flow_view.dart';
import 'package:intake/router/intake_flow_router.dart';

/// Анкета S4.1–S4.5 — один экран (D55): открывает скоуп `IntakeDiModule`
/// первым и закрывает последним. Тела шагов живут внутри и делят скоуп —
/// одну сессию анкеты и один сервис отправки (скоупы считают ссылки).
class IntakeFlowScreen extends StatelessWidget {
  const IntakeFlowScreen({
    required this.router,
    this.module = const IntakeDiModule(),
    super.key,
  });

  final IntakeFlowRouter router;
  final IntakeDiModule module;

  @override
  Widget build(BuildContext context) => DiScopeWidget<IntakeDiModule>(
    module: module,
    builder: (context, module) => BlocProvider<IntakeFlowBloc>(
      create: (_) =>
          module.get<IntakeFlowBloc>()..add(const IntakeFlowStartedEvent()),
      child: IntakeFlowView(router: router, module: module),
    ),
  );
}
