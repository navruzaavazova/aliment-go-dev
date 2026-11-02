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

  /// Чипсы на экране в порядке [values] (D73): [showsHints] `false` — ни
  /// одной (производство не возбуждено или окончено, только текст);
  /// `true` — без «Не возбуждено» и «Производство окончено»: статус уже
  /// спросила анкета. Нумерация в `message` — по отмеченным, как раньше (D49).
  static List<SituationHint> visible({required bool showsHints}) => showsHints
      ? values
            .where((hint) => hint != notInitiated && hint != proceedingsClosed)
            .toList(growable: false)
      : const <SituationHint>[];
}
