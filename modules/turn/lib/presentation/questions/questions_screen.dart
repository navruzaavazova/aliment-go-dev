import 'package:common_base/bloc.dart';
import 'package:common_base/di.dart';
import 'package:flutter/widgets.dart';
import 'package:turn/di/questions_di_module.dart';
import 'package:turn/domain/entities/questions_target.dart';
import 'package:turn/presentation/questions/bloc/questions_bloc.dart';
import 'package:turn/presentation/questions/questions_view.dart';
import 'package:turn/router/questions_router.dart';

/// Точка входа на S7 — единственное место экрана, где трогают DI-контейнер.
class QuestionsScreen extends StatelessWidget {
  const QuestionsScreen({
    required this.target,
    required this.router,
    this.module = const QuestionsDiModule(),
    super.key,
  });

  /// Ход с `need_info` или вопросы спецблока (D74).
  final QuestionsTarget target;
  final QuestionsRouter router;
  final QuestionsDiModule module;

  @override
  Widget build(BuildContext context) => DiScopeWidget<QuestionsDiModule>(
    module: module,
    builder: (context, module) => BlocProvider<QuestionsBloc>(
      create: (_) =>
          module.get<QuestionsBloc>(param1: target)
            ..add(const QuestionsRequested()),
      child: QuestionsView(router: router),
    ),
  );
}
