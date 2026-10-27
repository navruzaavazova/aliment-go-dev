import 'package:cases/di/cases_di_module.dart';
import 'package:cases/presentation/actions/rename/bloc/rename_case_bloc.dart';
import 'package:cases/presentation/cases/bloc/cases_bloc.dart';
import 'package:cases/presentation/cases/cases_view.dart';
import 'package:cases/router/cases_router.dart';
import 'package:common_base/bloc.dart';
import 'package:common_base/di.dart';
import 'package:flutter/widgets.dart';

/// Точка входа списка дел S2 — единственное место экрана, где трогают DI.
class CasesScreen extends StatelessWidget {
  const CasesScreen({
    required this.router,
    this.module = const CasesDiModule(),
    super.key,
  });

  final CasesRouter router;
  final CasesDiModule module;

  @override
  Widget build(BuildContext context) => DiScopeWidget<CasesDiModule>(
    module: module,
    builder: (context, module) => BlocProvider<CasesBloc>(
      create: (_) => module.get<CasesBloc>()..add(const CasesRequested()),
      child: CasesView(
        router: router,
        // Шит переименования — свой блок; контейнер трогают только здесь.
        renameBloc: (summary) => module.get<RenameCaseBloc>(param1: summary),
      ),
    ),
  );
}
