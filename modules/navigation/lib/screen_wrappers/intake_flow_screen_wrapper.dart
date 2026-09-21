import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';
import 'package:intake/intake.dart';
import 'package:navigation/router_impls/intake_flow_router_impl.dart';

/// Враппер корня анкеты `/intake` — защищённого роута со вложенным стеком
/// шагов (`docs/code_rules/navigation.md`, «Вложенные флоу»).
///
/// `AutoRouter` здесь, а не в модуле анкеты: модуль о библиотеке навигации
/// не знает. Пока корень читает черновик, стек пуст и рисует фон темы;
/// затем корень сам открывает шаги до того, где человек остановился.
@RoutePage()
class IntakeFlowScreenWrapper extends StatelessWidget {
  const IntakeFlowScreenWrapper({super.key});

  @override
  Widget build(BuildContext context) => const IntakeFlowScreen(
    router: IntakeFlowRouterImpl(),
    child: AutoRouter(),
  );
}
