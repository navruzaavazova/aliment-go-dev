import 'package:common_base/bloc.dart';
import 'package:common_base/di.dart';
import 'package:flutter/widgets.dart';
import 'package:intake/di/intake_di_module.dart';
import 'package:intake/presentation/writ/bloc/writ_bloc.dart';
import 'package:intake/presentation/writ/writ_view.dart';

/// Тело S4.3 в оболочке анкеты — единственное место шага, где трогают
/// DI-контейнер. Скоуп общий с анкетой: его держит `IntakeFlowScreen`.
class WritScreen extends StatelessWidget {
  const WritScreen({this.module = const IntakeDiModule(), super.key});

  final IntakeDiModule module;

  @override
  Widget build(BuildContext context) => DiScopeWidget<IntakeDiModule>(
    module: module,
    builder: (context, module) => BlocProvider<WritBloc>(
      create: (_) => module.get<WritBloc>(),
      child: const WritView(),
    ),
  );
}
