import 'package:alimony_core/alimony_core.dart';
import 'package:test/test.dart';

import '../support/contract_paths.dart';

/// Производственный календарь в ядре — копия `contract/calendar/ru/*.json`
/// (AG-0055, D87): источник истины — JSON, его же читает бэкенд. Тест держит
/// копию в синхронизации — день за днём, а не сверкой констант.
void main() {
  final calendar = WorkingDayCalendar.ru();
  final files = contractJsonFiles('calendar/ru');

  test('календарь в contract/ есть', () {
    expect(files, isNotEmpty);
  });

  test('ядро покрывает ровно годы из contract/', () {
    final years = {
      for (final file in files) (readJsonFile(file)! as Map)['year'] as int,
    };
    final covered = {
      for (var year = 1990; year <= 2100; year++)
        if (calendar.covers(year)) year,
    };

    expect(covered, years);
  });

  for (final file in files) {
    final json = readJsonFile(file)! as Map<String, dynamic>;
    final year = json['year'] as int;
    final nonWorkingWeekdays = _dates(json['non_working_weekdays']);
    final workingWeekends = _dates(json['working_weekends']);

    group('$year', () {
      test('файл назван годом', () {
        expect(file.uri.pathSegments.last, '$year.json');
      });

      test('даты внутри года; нерабочие — будни, рабочие — сб и вс', () {
        for (final date in nonWorkingWeekdays) {
          expect(date.year, year, reason: '$date');
          expect(_isWeekend(date), isFalse, reason: '$date');
        }
        for (final date in workingWeekends) {
          expect(date.year, year, reason: '$date');
          expect(_isWeekend(date), isTrue, reason: '$date');
        }
      });

      test('день за днём совпадает с ядром', () {
        for (final date in _daysOf(year)) {
          final expected = _isWeekend(date)
              ? workingWeekends.contains(date)
              : !nonWorkingWeekdays.contains(date);

          expect(calendar.isWorkingDay(date), expected, reason: '$date');
        }
      });

      test('рабочих дней — working_days', () {
        final count = _daysOf(year)
            .where((date) => calendar.isWorkingDay(date)!)
            .length;

        expect(count, json['working_days']);
      });
    });
  }
}

Set<DateTime> _dates(Object? json) =>
    (json! as List).cast<String>().map(DateTime.parse).toSet();

bool _isWeekend(DateTime date) =>
    date.weekday == DateTime.saturday || date.weekday == DateTime.sunday;

Iterable<DateTime> _daysOf(int year) sync* {
  for (
    var date = DateTime(year);
    date.year == year;
    date = DateTime(date.year, date.month, date.day + 1)
  ) {
    yield date;
  }
}
