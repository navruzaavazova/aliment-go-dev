import 'package:common_base/bloc.dart';
import 'package:common_base/di.dart';
import 'package:flutter/widgets.dart';
import 'package:turn/di/turn_di_module.dart';
import 'package:turn/domain/entities/turn_target.dart';
import 'package:turn/presentation/bloc/turn_bloc.dart';
import 'package:turn/presentation/turn_view.dart';
import 'package:turn/router/turn_router.dart';

/// Точка входа на S6 — единственное место экрана, где трогают DI-контейнер.
class TurnScreen extends StatelessWidget {
  const TurnScreen({
    required this.target,
    required this.router,
    this.module = const TurnDiModule(),
    super.key,
  });

  final TurnTarget target;
  final TurnRouter router;
  final TurnDiModule module;

  @override
  Widget build(BuildContext context) => DiScopeWidget<TurnDiModule>(
    module: module,
    builder: (context, module) => BlocProvider<TurnBloc>(
      create: (_) =>
          module.get<TurnBloc>(param1: target)..add(const TurnWatchRequested()),
      child: TurnView(router: router),
    ),
  );
}
