import 'package:network/network.dart';
import 'package:test/test.dart';

void main() {
  group('ObjectParser', () {
    final parser = ObjectParser((json) => json['id'] as int);

    test('объект → модель', () {
      expect(parser.parse({'id': 7}), 7);
    });

    test('не объект → ParseError', () {
      expect(() => parser.parse([1, 2]), throwsA(isA<ParseError>()));
    });

    test('ошибка конвертера → ParseError с причиной', () {
      expect(
        () => parser.parse({'id': 'seven'}),
        throwsA(
          isA<ParseError>().having((e) => e.cause, 'cause', isA<TypeError>()),
        ),
      );
    });
  });

  group('ListParser', () {
    final parser = ListParser((json) => json['id'] as int);

    test('массив объектов → список', () {
      expect(
        parser.parse([
          {'id': 1},
          {'id': 2},
        ]),
        [1, 2],
      );
    });

    test('forKey берёт массив из поля объекта', () {
      final keyed = ListParser((json) => json['id'] as int, forKey: 'items');

      expect(
        keyed.parse({
          'items': [
            {'id': 3},
          ],
        }),
        [3],
      );
    });

    test('не массив → ParseError', () {
      expect(() => parser.parse({'id': 1}), throwsA(isA<ParseError>()));
    });

    test('элемент не объект → ParseError', () {
      expect(() => parser.parse([1]), throwsA(isA<ParseError>()));
    });

    test('forKey отсутствует → ParseError', () {
      final keyed = ListParser((json) => json['id'] as int, forKey: 'items');

      expect(
        () => keyed.parse({'other': <Object?>[]}),
        throwsA(isA<ParseError>()),
      );
    });
  });

  group('RawParser', () {
    final parser = RawParser(int.parse);

    test('строка → модель', () {
      expect(parser.parse('42'), 42);
    });

    test('не строка → ParseError', () {
      expect(() => parser.parse(42), throwsA(isA<ParseError>()));
    });

    test('ошибка конвертера → ParseError', () {
      expect(() => parser.parse('x'), throwsA(isA<ParseError>()));
    });
  });
}
