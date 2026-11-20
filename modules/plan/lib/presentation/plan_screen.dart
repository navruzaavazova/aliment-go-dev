import 'package:common_base/bloc.dart';
import 'package:common_base/di.dart';
import 'package:flutter/widgets.dart';
import 'package:plan/di/plan_di_module.dart';
import 'package:plan/domain/entities/plan_target.dart';
import 'package:plan/domain/services/plan_lawyer_contacts.dart';
import 'package:plan/domain/services/plan_links.dart';
import 'package:plan/presentation/bloc/plan_bloc.dart';
import 'package:plan/presentation/plan_view.dart';
import 'package:plan/router/plan_router.dart';

/// Точка входа на S8 — единственное место экрана, где трогают DI-контейнер.
class PlanScreen extends StatelessWidget {
  const PlanScreen({
    required this.target,
    required this.router,
    this.module = const PlanDiModule(),
    super.key,
  });

  /// Ход `ready` или `stop`: дело и ход в нём.
  final PlanTarget target;
  final PlanRouter router;
  final PlanDiModule module;

  @override
  Widget build(BuildContext context) => DiScopeWidget<PlanDiModule>(
    module: module,
    builder: (context, module) => BlocProvider<PlanBloc>(
      create: (_) =>
          module.get<PlanBloc>(param1: target)..add(const PlanRequested()),
      child: PlanView(
        router: router,
        links: module.get<PlanLinks>(),
        lawyer: module.get<PlanLawyerContacts>(),
      ),
    ),
  );
}
