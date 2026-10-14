import 'package:common_base/bloc.dart';
import 'package:common_base/di.dart';
import 'package:flutter/widgets.dart';
import 'package:intake/di/intake_di_module.dart';
import 'package:intake/domain/services/intake_links.dart';
import 'package:intake/presentation/debtor/bloc/debtor_bloc.dart';
import 'package:intake/presentation/debtor/debtor_view.dart';

/// Тело S4.6 в оболочке анкеты — единственное место шага, где трогают
/// DI-контейнер. Скоуп общий с анкетой: его держит `IntakeFlowScreen`.
class DebtorScreen extends StatelessWidget {
  const DebtorScreen({this.module = const IntakeDiModule(), super.key});

  final IntakeDiModule module;

  @override
  Widget build(BuildContext context) => DiScopeWidget<IntakeDiModule>(
    module: module,
    builder: (context, module) => BlocProvider<DebtorBloc>(
      create: (_) => module.get<DebtorBloc>(),
      child: DebtorView(links: module.get<IntakeLinks>()),
    ),
  );
}
