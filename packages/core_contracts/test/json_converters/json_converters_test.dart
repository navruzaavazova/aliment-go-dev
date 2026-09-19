import 'dart:typed_data';

import 'package:core_contracts/core_contracts.dart';
import 'package:test/test.dart';

void main() {
  group('DateTimeNullableJson', () {
    const converter = DateTimeNullableJson();

    test('null → null в обе стороны', () {
      expect(converter.fromJson(null), isNull);
      expect(converter.toJson(null), isNull);
    });

    test('ISO-8601 round trip', () {
      final date = DateTime.utc(2026, 9, 1, 12, 30);

      expect(converter.toJson(date), '2026-09-01T12:30:00.000Z');
      expect(converter.fromJson('2026-09-01T12:30:00.000Z'), date);
    });

    test('невалидная строка → null', () {
      expect(converter.fromJson('not a date'), isNull);
    });
  });

  group('Uint8ListJson', () {
    const converter = Uint8ListJson();

    test('base64 round trip', () {
      final bytes = Uint8List.fromList([1, 2, 3, 250]);

      expect(converter.fromJson(converter.toJson(bytes)), bytes);
    });
  });
}
