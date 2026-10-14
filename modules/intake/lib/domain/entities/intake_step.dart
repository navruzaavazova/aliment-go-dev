/// Шаги анкеты (S4.1–S4.6). Порядок объявления — порядок прохождения:
/// «О должнике» (S4.6) стоит пятым, перед подачами (D64).
enum IntakeStep {
  /// S4.1 — стороны: взыскатель и должник.
  parties,

  /// S4.2 — дети.
  children,

  /// S4.3 — исполнительный документ и размер алиментов.
  writ,

  /// S4.4 — производство и долг.
  enforcement,

  /// S4.6 — о должнике: вопросы группы 1 клиента.
  debtor,

  /// S4.5 — что уже подавалось.
  submissions;

  /// Номер шага для подзаголовка «Анкета · шаг N из 6».
  int get number => index + 1;

  /// Всего шагов.
  static int get count => values.length;

  /// Прогресс в шапке — доля пройденных шагов: 1/6 · 2/6 … 6/6.
  double get progress => number / count;

  /// Следующий шаг или `null` на последнем — дальше ситуация (S5).
  IntakeStep? get next => this == values.last ? null : values[index + 1];

  /// Предыдущий шаг или `null` на первом — «назад» выходит из анкеты.
  IntakeStep? get previous => this == values.first ? null : values[index - 1];
}
