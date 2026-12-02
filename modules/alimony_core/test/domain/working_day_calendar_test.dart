import 'package:alimony_core/alimony_core.dart';
import 'package:test/test.dart';

void main() {
  final calendar = WorkingDayCalendar.ru();

  group('WorkingDayCalendar — 2026', () {
    test('247 рабочих дней в году', () {
      var count = 0;
      for (
        var d = DateTime(2026);
        d.year == 2026;
        d = DateTime(d.year, d.month, d.day + 1)
      ) {
        if (calendar.isWorkingDay(d)!) count++;
      }

      expect(count, 247);
    });

    test('праздники, переносы и выходные — не рабочие', () {
      for (final date in [
        DateTime(2026),
        DateTime(2026, 1, 9), // перенос с 3 января
        DateTime(2026, 3, 9), // 8 Марта в воскресенье
        DateTime(2026, 5, 11), // 9 Мая в субботу
        DateTime(2026, 12, 31), // перенос с 4 января
        DateTime(2026, 9, 26), // суббота
      ]) {
        expect(calendar.isWorkingDay(date), isFalse, reason: '$date');
      }
      expect(calendar.isWorkingDay(DateTime(2026, 1, 12)), isTrue);
    });

    test('год вне календаря — null', () {
      expect(calendar.covers(2028), isFalse);
      expect(calendar.isWorkingDay(DateTime(2028, 1, 11)), isNull);
    });
  });

  group('addWorkingDays', () {
    test('день отсчёта — день 0, считаются только рабочие', () {
      // Пт 18.09 → пн 21.09 — первый рабочий день.
      expect(
        calendar.addWorkingDays(DateTime(2026, 9, 18), 1),
        DateTime(2026, 9, 21),
      );
      // 16 рабочих дней от чт 03.09: три с половиной недели без праздников.
      expect(
        calendar.addWorkingDays(DateTime(2026, 9, 3), 16),
        DateTime(2026, 9, 25),
      );
    });

    test('праздники пропускаются', () {
      // Ср 30.12 → чт 31.12 выходной (перенос) → 1–10.01.2027 каникулы.
      expect(
        calendar.addWorkingDays(DateTime(2026, 12, 30), 1),
        DateTime(2027, 1, 11),
      );
      // Пт 06.03 → пн 09.03 выходной → вт 10.03.
      expect(
        calendar.addWorkingDays(DateTime(2026, 3, 6), 1),
        DateTime(2026, 3, 10),
      );
      // Старт в непокрытом году не мешает: считаются дни после него, 1–9 января — выходные.
      expect(
        calendar.addWorkingDays(DateTime(2025, 12, 31), 1),
        DateTime(2026, 1, 12),
      );
    });

    test('время суток на входе отбрасывается', () {
      expect(
        calendar.addWorkingDays(DateTime(2026, 9, 18, 23, 59), 1),
        DateTime(2026, 9, 21),
      );
    });

    test('путь за границу покрытых лет — null', () {
      // Чт 30.12.2027 → пт 31.12 выходной (перенос) → 2028 — вне календаря.
      expect(calendar.addWorkingDays(DateTime(2027, 12, 30), 1), isNull);
      expect(calendar.addWorkingDays(DateTime(2028, 2), 1), isNull);
    });

    test('days < 1 — null', () {
      expect(calendar.addWorkingDays(DateTime(2026, 9, 18), 0), isNull);
    });
  });

  group('addCalendarDays', () {
    test('сутки без переноса с выходного, год не ограничен', () {
      // Ср 16.09 + 10 = сб 26.09 — остаётся субботой (⏳ Q41).
      expect(
        calendar.addCalendarDays(DateTime(2026, 9, 16), 10),
        DateTime(2026, 9, 26),
      );
      expect(
        calendar.addCalendarDays(DateTime(2026, 12, 28), 10),
        DateTime(2027, 1, 7),
      );
    });
  });
}
