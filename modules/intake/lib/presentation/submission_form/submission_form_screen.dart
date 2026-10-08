import 'package:common_base/bloc.dart';
import 'package:common_base/di.dart';
import 'package:flutter/widgets.dart';
import 'package:intake/di/submission_form_di_module.dart';
import 'package:intake/presentation/submission_form/bloc/submission_form_bloc.dart';
import 'package:intake/presentation/submission_form/submission_form_args.dart';
import 'package:intake/presentation/submission_form/submission_form_view.dart';
import 'package:intake/router/submission_form_router.dart';

/// Форма подачи S4.5b — единственное место экрана, где трогают DI.
///
/// Роут поверх анкеты или S9 (AG-0022) со своим скоупом: черновика анкеты
/// форма не знает.
class SubmissionFormScreen extends StatelessWidget {
  const SubmissionFormScreen({
    required this.args,
    required this.router,
    this.module = const SubmissionFormDiModule(),
    super.key,
  });

  final SubmissionFormArgs args;
  final SubmissionFormRouter router;
  final SubmissionFormDiModule module;

  @override
  Widget build(BuildContext context) => DiScopeWidget<SubmissionFormDiModule>(
    module: module,
    builder: (context, module) => BlocProvider<SubmissionFormBloc>(
      create: (_) => module.get<SubmissionFormBloc>(param1: args),
      child: SubmissionFormView(router: router),
    ),
  );
}
