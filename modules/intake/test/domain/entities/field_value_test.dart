import 'package:flutter_test/flutter_test.dart';
import 'package:intake/domain/entities/field_value.dart';

void main() {
  group('FieldValue', () {
    test('три состояния различимы — на этом стоит семантика фактов (D44)', () {
      const empty = FieldEmpty<String>();
      const unknown = FieldUnknown<String>();
      const filled = FieldFilled('Москва, ул. Мира, 5');

      expect(empty.isEmpty, isTrue);
      expect(empty.isUnknown, isFalse);
      expect(unknown.isUnknown, isTrue);
      expect(unknown.isEmpty, isFalse);
      expect(filled.isEmpty, isFalse);
      expect(filled.isUnknown, isFalse);
      expect(empty, isNot(unknown));
      expect(unknown, isNot(filled));
    });

    test('значение достаётся только у заполненного', () {
      expect(const FieldEmpty<String>().valueOrNull, isNull);
      expect(const FieldUnknown<String>().valueOrNull, isNull);
      expect(const FieldFilled('Иванов И. И.').valueOrNull, 'Иванов И. И.');
    });

    test('равенство по состоянию и значению', () {
      expect(const FieldFilled('а'), const FieldFilled('а'));
      expect(const FieldFilled('а'), isNot(const FieldFilled('б')));
      expect(const FieldEmpty<String>(), const FieldEmpty<String>());
    });
  });
}
