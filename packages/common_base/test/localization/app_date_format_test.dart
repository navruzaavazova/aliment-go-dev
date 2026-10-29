import 'package:common_base/localization.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // Символы дат подгружаются один раз: без этого DateFormat с явной локалью
  // падает — ровно то, что в приложении делает bootstrap до runApp.
  setUpAll(AppDateFormat.ensureInitialized);

  const ru = Locale('ru');

  // Входы — локальные DateTime или UTC-момент со сверкой через toLocal():
  // так тест не зависит от часового пояса машины.
  final evening = DateTime(2026, 9, 4, 18, 30);

  group('форматы', () {
    test('дата, время и дата-время', () {
      expect(AppDateFormat.date(evening, ru), '04.09.2026');
      expect(AppDateFormat.time(evening, ru), '18:30');
      expect(AppDateFormat.dateTime(evening, ru), '04.09.2026, 18:30');
    });

    test('день и месяц — словом и сокращённо, в родительном падеже', () {
      final date = DateTime(2026, 10, 12);

      expect(AppDateFormat.dayMonth(date, ru), '12 октября');
      expect(AppDateFormat.dayMonthShort(date, ru), '12 окт.');
      expect(AppDateFormat.dayMonthYear(date, ru), '12 октября 2026');
    });

    test('неподдерживаемая локаль форматируется как ru, а не падает', () {
      expect(
        AppDateFormat.dateTime(evening, const Locale('en', 'US')),
        AppDateFormat.dateTime(evening, ru),
      );
    });
  });

  group('часовой пояс', () {
    test('UTC-момент показывается в локальной зоне устройства', () {
      final moment = DateTime.utc(2026, 9, 4, 20, 30);

      expect(
        AppDateFormat.dateTime(moment, ru),
        AppDateFormat.dateTime(moment.toLocal(), ru),
      );
    });

    test('календарная дата без времени не сдвигается', () {
      expect(
        AppDateFormat.date(DateTime.parse('2026-09-04'), ru),
        '04.09.2026',
      );
    });
  });
}
