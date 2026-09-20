import 'package:flutter/widgets.dart';

/// Тайминги и кривые переходов между экранами графа.
///
/// Числа перенесены из olamiz как умолчание: пакет дизайна AG-0006 про
/// движение молчит — ни таймингов, ни вида переходов в `design.md` нет.
// TODO(Javoh): ⏳ вопрос дизайнеру — тайминги и вид переходов alimentgo
// (`.workflow/tasks/AG-0007/01-analysis.md`, «Открытые вопросы»).
abstract final class NavigationMotion {
  /// Кроссфейд между корневыми экранами.
  static const Duration rootFade = Duration(milliseconds: 240);

  /// То же при включённом «уменьшить движение».
  static const Duration rootFadeReduced = Duration(milliseconds: 200);

  /// Кривая кроссфейда.
  static const Curve rootFadeCurve = Curves.easeInOut;

  /// Экран поверх текущего (регистрация, код, восстановление пароля):
  /// въезжает снизу.
  static const Duration slideUp = Duration(milliseconds: 260);

  /// То же при «уменьшить движение» — движения нет, короткий фейд.
  static const Duration slideUpReduced = Duration(milliseconds: 200);

  /// Кривая въезда снизу.
  static const Curve slideUpCurve = Curves.easeOutCubic;

  /// Длительность кроссфейда для текущих настроек доступности.
  ///
  /// Читается на создании роута, а не на каждом кадре: системную настройку
  /// посреди перехода не переключают.
  static Duration rootFadeOf(BuildContext context) =>
      MediaQuery.disableAnimationsOf(context) ? rootFadeReduced : rootFade;

  /// Длительность въезда снизу для текущих настроек доступности.
  static Duration slideUpOf(BuildContext context) =>
      MediaQuery.disableAnimationsOf(context) ? slideUpReduced : slideUp;
}
