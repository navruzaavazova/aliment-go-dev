import 'package:alimony_core/alimony_core.dart';
import 'package:test/test.dart';

void main() {
  group('MonthPeriod', () {
    test('месяцы ГГГГ-ММ, туда и обратно', () {
      const period = MonthPeriod(
        fromMonth: YearMonth(2023, 3),
        toMonth: YearMonth(2024, 11),
      );

      expect(period.toJson(), {'from_month': '2023-03', 'to_month': '2024-11'});
      expect(MonthPeriod.fromJson(period.toJson()), period);
      expect(period.isToToday, isFalse);
    });

    test('по сегодня — to_month null, ключ в JSON остаётся', () {
      const period = MonthPeriod(fromMonth: YearMonth(2023, 3));

      expect(period.isToToday, isTrue);
      expect(period.toJson(), {'from_month': '2023-03', 'to_month': null});
    });

    test('нечитаемые начало и конец — FormatException, а не «по сегодня»', () {
      expect(
        () => MonthPeriod.fromJson(const {'from_month': '2023-13'}),
        throwsFormatException,
      );
      expect(
        () => MonthPeriod.fromJson(const {
          'from_month': '2023-03',
          'to_month': '03.2024',
        }),
        throwsFormatException,
      );
    });

    test('не разбирается как Period или YearPeriod и наоборот (урок D66)', () {
      const month = {'from_month': '2023-03', 'to_month': null};

      expect(() => Period.fromJson(month), throwsA(anything));
      expect(() => YearPeriod.fromJson(month), throwsA(anything));
      expect(
        () => MonthPeriod.fromJson(const {'from': '2023-03-01', 'to': null}),
        throwsA(anything),
      );
      expect(
        () => MonthPeriod.fromJson(const {'from_year': 2023, 'to_year': null}),
        throwsA(anything),
      );
    });
  });

  group('YearMonth', () {
    test('tryParse и порядок', () {
      expect(YearMonth.tryParse('2024-01'), const YearMonth(2024, 1));
      expect(YearMonth.tryParse('2024-1'), isNull);
      expect(YearMonth.tryParse('2024-00'), isNull);
      expect(
        const YearMonth(2023, 12).compareTo(const YearMonth(2024, 1)),
        isNegative,
      );
    });
  });
}
