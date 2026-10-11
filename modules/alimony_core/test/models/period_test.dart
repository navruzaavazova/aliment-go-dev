import 'package:alimony_core/alimony_core.dart';
import 'package:test/test.dart';

void main() {
  group('Period', () {
    test('«с — по»: даты без времени', () {
      final period = Period(
        from: DateTime.parse('2023-01-01'),
        to: DateTime.parse('2024-06-30'),
      );

      expect(period.toJson(), {'from': '2023-01-01', 'to': '2024-06-30'});
      expect(Period.fromJson(period.toJson()), period);
    });

    test('«по сегодня» — to: null', () {
      final period = Period(from: DateTime.parse('2023-01-01'));

      expect(period.toJson(), {'from': '2023-01-01', 'to': null});
      expect(Period.fromJson(const {'from': '2023-01-01'}), period);
    });
  });
}
