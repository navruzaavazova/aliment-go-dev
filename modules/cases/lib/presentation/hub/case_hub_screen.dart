import 'package:cases/di/case_hub_di_module.dart';
import 'package:cases/presentation/actions/rename/bloc/rename_case_bloc.dart';
import 'package:cases/presentation/hub/bloc/case_hub_bloc.dart';
import 'package:cases/presentation/hub/case_hub_view.dart';
import 'package:cases/router/case_hub_router.dart';
import 'package:common_base/bloc.dart';
import 'package:common_base/di.dart';
import 'package:flutter/widgets.dart';

/// Точка входа хаба дела S3 — единственное место экрана, где трогают DI.
class CaseHubScreen extends StatelessWidget {
  const CaseHubScreen({
    required this.caseId,
    required this.router,
    this.module = const CaseHubDiModule(),
    super.key,
  });

  final String caseId;
  final CaseHubRouter router;
  final CaseHubDiModule module;

  @override
  Widget build(BuildContext context) => DiScopeWidget<CaseHubDiModule>(
    module: module,
    builder: (context, module) => BlocProvider<CaseHubBloc>(
      create: (_) =>
          module.get<CaseHubBloc>(param1: caseId)
            ..add(const CaseHubRequested()),
      child: CaseHubView(
        router: router,
        // Шит переименования — свой блок; контейнер трогают только здесь.
        renameBloc: (summary) => module.get<RenameCaseBloc>(param1: summary),
      ),
    ),
  );
}
