import 'package:alimony_core/alimony_core.dart';
import 'package:test/test.dart';

void main() {
  group('YearPeriod', () {
    test('годы — snake_case, туда и обратно', () {
      const period = YearPeriod(fromYear: 2022, toYear: 2024);

      expect(period.toJson(), {'from_year': 2022, 'to_year': 2024});
      expect(YearPeriod.fromJson(period.toJson()), period);
    });

    test('один год — from_year = to_year', () {
      expect(
        YearPeriod.fromJson(const {'from_year': 2023, 'to_year': 2023}),
        const YearPeriod(fromYear: 2023, toYear: 2023),
      );
    });
  });
}
