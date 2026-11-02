/// Чипса ситуации на S5 (SPEC модуля 04 §3). Порядок — как в макете: в нём же
/// чипсы стоят на экране и нумеруются в `message`.
///
/// [phrase] — формулировка, которая уходит в модель: это данные хода,
/// а не текст экрана, поэтому она здесь, а не в ARB (D49). Подпись чипсы
/// на экране — из ARB и совпадает с [phrase]; расхождение ловит тест.
enum SituationHint {
  bailiffInactive('Пристав бездействует'),
  hidesIncome('Скрывает доход'),
  debtorHiding('Должник скрывается'),
  notInitiated('Не возбуждено'),
  proceedingsClosed('Производство окончено');

  const SituationHint(this.phrase);

  final String phrase;

  /// Чипсы на экране в порядке [values] для набора [set] (D73). Нумерация
  /// в `message` — по отмеченным, как раньше (D49).
  static List<SituationHint> visible(SituationHintSet set) => switch (set) {
    SituationHintSet.none => const <SituationHint>[],
    SituationHintSet.withoutStatus =>
      values
          .where((hint) => hint != notInitiated && hint != proceedingsClosed)
          .toList(growable: false),
    SituationHintSet.all => values,
  };
}

/// Какие чипсы показывает S5 (D73). Выбирает вызывающий экран по статусу
/// производства дела — сама S5 статуса не знает.
enum SituationHintSet {
  /// Производства нет (не возбуждено, окончено) — только поле: чипсы
  /// про действующее дело.
  none,

  /// «Возбуждено» — без «Не возбуждено» и «Производство окончено»: статус
  /// известен с шага 1 анкеты.
  withoutStatus,

  /// Статус неизвестен (дело до AG-0034, «не знаю», S2 без фактов) — все.
  all,
}
