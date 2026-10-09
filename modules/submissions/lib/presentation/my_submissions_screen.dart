import 'package:common_base/bloc.dart';
import 'package:common_base/di.dart';
import 'package:flutter/widgets.dart';
import 'package:submissions/di/my_submissions_di_module.dart';
import 'package:submissions/domain/entities/submissions_target.dart';
import 'package:submissions/presentation/bloc/my_submissions_bloc.dart';
import 'package:submissions/presentation/my_submissions_view.dart';
import 'package:submissions/router/my_submissions_router.dart';

/// Точка входа «Мои подачи» — единственное место экрана, где трогают DI.
class MySubmissionsScreen extends StatelessWidget {
  const MySubmissionsScreen({
    required this.target,
    required this.router,
    this.module = const MySubmissionsDiModule(),
    super.key,
  });

  final SubmissionsTarget target;
  final MySubmissionsRouter router;
  final MySubmissionsDiModule module;

  @override
  Widget build(BuildContext context) => DiScopeWidget<MySubmissionsDiModule>(
    module: module,
    builder: (context, module) => BlocProvider<MySubmissionsBloc>(
      create: (_) =>
          module.get<MySubmissionsBloc>(param1: target)
            ..add(const MySubmissionsRequested()),
      child: MySubmissionsView(router: router),
    ),
  );
}
