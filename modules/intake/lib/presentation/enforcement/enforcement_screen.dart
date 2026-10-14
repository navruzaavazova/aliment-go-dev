import 'package:common_base/bloc.dart';
import 'package:common_base/di.dart';
import 'package:flutter/widgets.dart';
import 'package:intake/di/intake_di_module.dart';
import 'package:intake/domain/services/intake_links.dart';
import 'package:intake/presentation/enforcement/bloc/enforcement_bloc.dart';
import 'package:intake/presentation/enforcement/enforcement_view.dart';
import 'package:intake/router/intake_flow_router.dart';

/// Тело S4.4 в оболочке анкеты — единственное место шага, где трогают
/// DI-контейнер. Скоуп общий с анкетой: его держит `IntakeFlowScreen`.
class EnforcementScreen extends StatelessWidget {
  const EnforcementScreen({
    required this.router,
    this.module = const IntakeDiModule(),
    super.key,
  });

  /// Роутер анкеты — выбор региона поверх неё.
  final IntakeFlowRouter router;
  final IntakeDiModule module;

  @override
  Widget build(BuildContext context) => DiScopeWidget<IntakeDiModule>(
    module: module,
    builder: (context, module) => BlocProvider<EnforcementBloc>(
      create: (_) => module.get<EnforcementBloc>(),
      child: EnforcementView(router: router, links: module.get<IntakeLinks>()),
    ),
  );
}
