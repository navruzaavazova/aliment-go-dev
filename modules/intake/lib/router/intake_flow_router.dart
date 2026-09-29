import 'package:flutter/widgets.dart';

/// Переходы анкеты. Шаги анкета меняет сама, внутри одного экрана (D55);
/// наружу — ситуация и выход. Реализация — в модуле навигации.
abstract interface class IntakeFlowRouter {
  /// Анкета пройдена: ситуация (S5) поверх анкеты — «назад» с неё вернёт
  /// на S4.5. Дело из анкеты S5 найдёт или создаст сама (D51).
  void openSituation(BuildContext context);

  /// «Назад» с S4.1 — закрыть анкету молча, черновик уже сохранён
  /// (SPEC §7.5).
  void close(BuildContext context);

  /// Диалог «Дело удалено» (`IntakeDialogs.showCaseGone`). Завершается,
  /// когда диалог закрыт.
  Future<void> showCaseGone(BuildContext context);

  /// Выйти из анкеты на список дел — после «Дело удалено».
  void leaveToCases(BuildContext context);
}
