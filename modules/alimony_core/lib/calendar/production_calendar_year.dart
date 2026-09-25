/// Производственный календарь РФ на один год: чем он отличается от «пн–пт
/// рабочие, сб–вс выходные».
///
/// Даты — `месяц * 100 + день` (`0223` — 23 февраля): `DateTime` не бывает
/// `const`, а календарь — константа ядра (D54).
class ProductionCalendarYear {
  const ProductionCalendarYear({
    required this.year,
    required this.nonWorkingWeekdays,
    this.workingWeekends = const {},
  });

  final int year;

  /// Будни, которые не работают: праздники и выходные, перенесённые на будни.
  final Set<int> nonWorkingWeekdays;

  /// Субботы и воскресенья, объявленные рабочими переносом.
  final Set<int> workingWeekends;
}
