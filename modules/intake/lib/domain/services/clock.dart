/// Часы анкеты: «сегодня» для проверок дат и возраст ребёнка.
///
/// Свои, а не из `auth`: фича от фичи не зависит (D46). В тестах
/// подменяются на фиксированную дату — иначе снимки и проверки «дата не
/// позже сегодняшней» поплыли бы вместе с календарём.
// TODO(AG-0010): поднять в `core_contracts`, когда часы понадобятся третьей
// фиче (docs/followups.md).
abstract interface class Clock {
  DateTime now();
}

extension ClockToday on Clock {
  /// Сегодня — локальная полночь, как у дат, введённых в поля.
  DateTime today() {
    final moment = now();

    return DateTime(moment.year, moment.month, moment.day);
  }
}
