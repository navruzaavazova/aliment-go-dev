import 'package:common_base/bloc.dart';
import 'package:common_base/di.dart';
import 'package:flutter/widgets.dart';
import 'package:history/di/case_history_di_module.dart';
import 'package:history/domain/entities/case_history_target.dart';
import 'package:history/presentation/bloc/case_history_bloc.dart';
import 'package:history/presentation/case_history_view.dart';
import 'package:history/router/case_history_router.dart';

/// Точка входа S10 — единственное место экрана, где трогают DI.
class CaseHistoryScreen extends StatelessWidget {
  const CaseHistoryScreen({
    required this.target,
    required this.router,
    this.module = const CaseHistoryDiModule(),
    super.key,
  });

  final CaseHistoryTarget target;
  final CaseHistoryRouter router;
  final CaseHistoryDiModule module;

  @override
  Widget build(BuildContext context) => DiScopeWidget<CaseHistoryDiModule>(
    module: module,
    builder: (context, module) => BlocProvider<CaseHistoryBloc>(
      create: (_) =>
          module.get<CaseHistoryBloc>(param1: target)
            ..add(const CaseHistoryRequested()),
      child: CaseHistoryView(router: router),
    ),
  );
}
