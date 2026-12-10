import 'package:alimony_core/calendar/production_calendar_year.dart';
import 'package:alimony_core/calendar/ru_production_calendar_2026.dart';
import 'package:alimony_core/calendar/ru_production_calendar_2027.dart';

/// Рабочие дни по производственному календарю РФ (architecture §6).
///
/// Считает только внутри покрытых календарём лет: путь, который выходит
/// за них, даёт `null` — угадывать чужой год ядро не берётся (D54).
/// Время суток в датах игнорируется: на входе и выходе — полночь, местное время.
class WorkingDayCalendar {
  WorkingDayCalendar(Iterable<ProductionCalendarYear> years)
    : _years = {for (final year in years) year.year: year};

  /// Календарь РФ на все годы, что есть в ядре: копия
  /// `contract/calendar/ru/*.json`, новый год — сюда же (AG-0055).
  factory WorkingDayCalendar.ru() => WorkingDayCalendar(const [
    ruProductionCalendar2026,
    ruProductionCalendar2027,
  ]);

  final Map<int, ProductionCalendarYear> _years;

  /// Год покрыт календарём.
  bool covers(int year) => _years.containsKey(year);

  /// Рабочий ли день [date]; `null` — год не покрыт.
  bool? isWorkingDay(DateTime date) {
    final year = _years[date.year];
    if (year == null) return null;

    final key = date.month * 100 + date.day;
    final isWeekend =
        date.weekday == DateTime.saturday || date.weekday == DateTime.sunday;

    return isWeekend
        ? year.workingWeekends.contains(key)
        : !year.nonWorkingWeekdays.contains(key);
  }

  /// [days]-й рабочий день после [from]; сам [from] — день 0.
  ///
  /// `null` — [days] < 1 или путь выходит за покрытые годы.
  DateTime? addWorkingDays(DateTime from, int days) {
    if (days < 1) return null;

    var date = _dateOnly(from);
    var left = days;
    while (left > 0) {
      date = DateTime(date.year, date.month, date.day + 1);
      final working = isWorkingDay(date);
      if (working == null) return null;
      if (working) left--;
    }

    return date;
  }

  /// [months] месяцев после [from] по ст. 16 ФЗ-229 (⏳ Q103, D89): то же
  /// число месяца; такого числа в месяце нет — его последний день; день
  /// нерабочий — следующий рабочий. Сам [from] — день 0.
  ///
  /// `null` — [months] < 1 или день срока с переносом вне покрытых лет.
  DateTime? addMonths(DateTime from, int months) {
    if (months < 1) return null;

    final month = from.month + months;
    // День 0 следующего месяца — последний день нужного: DateTime
    // нормализует и месяц больше 12.
    final lastDay = DateTime(from.year, month + 1, 0).day;
    var date = DateTime(
      from.year,
      month,
      from.day < lastDay ? from.day : lastDay,
    );
    while (true) {
      final working = isWorkingDay(date);
      if (working == null) return null;
      if (working) return date;
      date = DateTime(date.year, date.month, date.day + 1);
    }
  }

  /// [days] суток после [from], без переноса с выходного (⏳ Q41).
  /// Календарь не нужен — годом не ограничено.
  DateTime addCalendarDays(DateTime from, int days) =>
      DateTime(from.year, from.month, from.day + days);

  static DateTime _dateOnly(DateTime date) =>
      DateTime(date.year, date.month, date.day);
}
