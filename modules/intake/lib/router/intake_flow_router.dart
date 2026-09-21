import 'package:flutter/widgets.dart';
import 'package:intake/domain/entities/intake_step.dart';

/// Переходы анкеты целиком. Реализация — в модуле навигации: там вложенный
/// стек шагов и граф роутов.
abstract interface class IntakeFlowRouter {
  /// Собрать стек шагов с S4.1 до [upTo] одним действием, без анимации:
  /// повторный вход открывает шаг, где человек остановился, а «назад»
  /// с него ведёт на предыдущий.
  void openSteps(BuildContext context, IntakeStep upTo);

  /// Диалог «Дело удалено» (`IntakeDialogs.showCaseGone`). Завершается,
  /// когда диалог закрыт.
  Future<void> showCaseGone(BuildContext context);

  /// Выйти из анкеты на список дел — после «Дело удалено».
  void leaveIntake(BuildContext context);
}
