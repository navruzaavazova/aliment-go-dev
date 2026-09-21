/// Шаги анкеты (S4.1–S4.5). Порядок объявления — порядок прохождения.
enum IntakeStep {
  /// S4.1 — стороны: взыскатель и должник.
  parties,

  /// S4.2 — дети.
  children,

  /// S4.3 — исполнительный документ и размер алиментов.
  writ,

  /// S4.4 — производство и долг.
  enforcement,

  /// S4.5 — что уже подавалось.
  submissions;

  /// Номер шага для подзаголовка «Анкета · шаг N из 5».
  int get number => index + 1;

  /// Всего шагов.
  static int get count => values.length;

  /// Прогресс в шапке — доля пройденных шагов: 0,2 · 0,4 · 0,6 · 0,8 · 1.
  double get progress => number / count;

  /// Следующий шаг или `null` на последнем — дальше ситуация (S5).
  IntakeStep? get next => this == values.last ? null : values[index + 1];

  /// Предыдущий шаг или `null` на первом — «назад» выходит из анкеты.
  IntakeStep? get previous => this == values.first ? null : values[index - 1];
}
