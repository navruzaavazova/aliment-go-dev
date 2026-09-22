import 'package:flutter/widgets.dart';

/// Переходы с шага анкеты — один интерфейс на пять шагов: куда вести,
/// знает реализация, созданная для своего шага.
abstract interface class IntakeStepRouter {
  /// «Дальше» сохранено: следующий шаг анкеты. С S4.5 не зовётся —
  /// оттуда [openSituation].
  void goNext(BuildContext context);

  /// Анкета пройдена: ситуация (S5). Дело из анкеты S5 найдёт или создаст
  /// сама (D51).
  void openSituation(BuildContext context);

  /// «Назад» в шапке: предыдущий шаг с введённым на нём; с S4.1 — выход
  /// из анкеты молча, черновик уже сохранён (SPEC §7.5).
  void goBack(BuildContext context);
}
