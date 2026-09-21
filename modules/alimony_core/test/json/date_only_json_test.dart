import 'package:alimony_core/alimony_core.dart';
import 'package:test/test.dart';

void main() {
  group('DateOnlyJson', () {
    const converter = DateOnlyJson();

    test('дата пишется как yyyy-MM-dd, без времени', () {
      expect(converter.toJson(DateTime.parse('2026-01-05')), '2026-01-05');
      expect(converter.toJson(DateTime.parse('2026-12-31')), '2026-12-31');
    });

    test('round trip', () {
      final date = DateTime.parse('2018-05-01');

      expect(converter.fromJson(converter.toJson(date)), date);
    });
  });

  group('DateOnlyNullableJson', () {
    const converter = DateOnlyNullableJson();

    test('null → null в обе стороны: «не знаю» остаётся «не знаю»', () {
      expect(converter.fromJson(null), isNull);
      expect(converter.toJson(null), isNull);
    });

    test('нечитаемая дата → null, а не исключение', () {
      expect(converter.fromJson('когда-то в январе'), isNull);
    });
  });
}
