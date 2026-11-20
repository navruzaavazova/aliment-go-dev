import 'package:common_base/bloc.dart';
import 'package:common_base/di.dart';
import 'package:flutter/widgets.dart';
import 'package:intake/di/intake_di_module.dart';
import 'package:intake/domain/services/intake_links.dart';
import 'package:intake/presentation/status/bloc/status_bloc.dart';
import 'package:intake/presentation/status/status_view.dart';
import 'package:intake/router/intake_flow_router.dart';

/// Тело шага статуса в оболочке анкеты — единственное место шага, где
/// трогают DI-контейнер. Скоуп общий с анкетой: его держит `IntakeFlowScreen`.
class StatusScreen extends StatelessWidget {
  const StatusScreen({
    required this.router,
    this.module = const IntakeDiModule(),
    super.key,
  });

  /// Роутер анкеты — диалог смены статуса.
  final IntakeFlowRouter router;
  final IntakeDiModule module;

  @override
  Widget build(BuildContext context) => DiScopeWidget<IntakeDiModule>(
    module: module,
    builder: (context, module) => BlocProvider<StatusBloc>(
      create: (_) => module.get<StatusBloc>(),
      child: StatusView(
        router: router,
        links: module.get<IntakeLinks>(),
        statuses: module.target.statuses,
      ),
    ),
  );
}
