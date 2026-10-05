import 'package:common_base/bloc.dart';
import 'package:common_base/di.dart';
import 'package:flutter/widgets.dart';
import 'package:intake/di/intake_di_module.dart';
import 'package:intake/presentation/submission_form/bloc/submission_form_bloc.dart';
import 'package:intake/presentation/submission_form/submission_form_args.dart';
import 'package:intake/presentation/submission_form/submission_form_view.dart';
import 'package:intake/router/submission_form_router.dart';

/// Форма подачи S4.5b — единственное место экрана, где трогают DI.
///
/// Роут поверх анкеты: скоуп анкеты жив под ним, скоупы считают ссылки.
/// Сама форма из скоупа берёт только часы — черновика она не знает.
class SubmissionFormScreen extends StatelessWidget {
  const SubmissionFormScreen({
    required this.args,
    required this.router,
    this.module = const IntakeDiModule(),
    super.key,
  });

  final SubmissionFormArgs args;
  final SubmissionFormRouter router;
  final IntakeDiModule module;

  @override
  Widget build(BuildContext context) => DiScopeWidget<IntakeDiModule>(
    module: module,
    builder: (context, module) => BlocProvider<SubmissionFormBloc>(
      create: (_) => module.get<SubmissionFormBloc>(param1: args),
      child: SubmissionFormView(router: router),
    ),
  );
}
