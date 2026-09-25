/// Часы: «сейчас» для правил, которые зависят от даты, — срок кэша,
/// прошёл ли срок ответа.
///
/// В тестах подменяются фиксированной датой: иначе проверки и снимки
/// поплыли бы вместе с календарём. Общие с AG-0015; у `auth` и `intake`
/// пока свои `Clock` — у `auth` ещё и тики, свести их — `docs/followups.md`.
abstract interface class AppClock {
  DateTime now();
}

extension AppClockToday on AppClock {
  /// Сегодня — локальная полночь, как у календарных дат в фактах.
  DateTime today() {
    final moment = now();

    return DateTime(moment.year, moment.month, moment.day);
  }
}

/// Системные часы.
class SystemAppClock implements AppClock {
  const SystemAppClock();

  @override
  DateTime now() => DateTime.now();
}
