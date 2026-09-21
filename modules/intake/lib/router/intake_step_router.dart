import 'package:flutter/widgets.dart';

/// Переходы с шага анкеты — один интерфейс на пять шагов: куда вести,
/// знает реализация, созданная для своего шага.
abstract interface class IntakeStepRouter {
  /// «Дальше» сохранено: следующий шаг, после S4.5 — ситуация (S5).
  void goNext(BuildContext context);

  /// «Назад» в шапке: предыдущий шаг с введённым на нём; с S4.1 — выход
  /// из анкеты молча, черновик уже сохранён (SPEC §7.5).
  void goBack(BuildContext context);
}
