import 'package:test/test.dart';

import 'support/contract_files.dart';

/// Данные `contract/` — календарь по годам и эталонные векторы сроков —
/// проходят свои схемы (D88). Векторы ссылаются на `Deadline` и `Facts`:
/// их вход проверен и по схемам контракта.
void main() {
  group('календарь', () {
    final schema = schemaOf(contractFiles('calendar.schema.json').single);
    final years = contractFiles('.json')
        .where((file) => file.parent.path.endsWith('/calendar/ru'))
        .toList();

    test('годы есть', () {
      expect(years, isNotEmpty);
    });

    for (final file in years) {
      test('${relative(file)} — по схеме, файл назван годом', () {
        final document = readDocument(file)! as Map<String, dynamic>;
        final result = schema.validate(document);

        expect(result.isValid, isTrue, reason: '${result.errors}');
        expect(file.uri.pathSegments.last, '${document['year']}.json');
      });
    }

    test('схема отклоняет год с лишним полем и датой не по формату', () {
      final document = readDocument(years.first)! as Map<String, dynamic>;

      expect(schema.validate({...document, 'extra': 1}).isValid, isFalse);
      expect(
        schema.validate({
          ...document,
          'working_weekends': ['20.02.2027'],
        }).isValid,
        isFalse,
      );
    });
  });

  group('векторы сроков', () {
    final schema = schemaOf(contractFiles('deadlines.schema.json').single);
    final document =
        readDocument(contractFiles('deadlines.json').single)!
            as Map<String, dynamic>;

    test('contract/vectors/deadlines.json — по схеме', () {
      final result = schema.validate(document);

      expect(result.isValid, isTrue, reason: '${result.errors}');
    });

    test('схема отклоняет вектор с Deadline не по контракту', () {
      final vectors = (document['vectors'] as List)
          .cast<Map<String, dynamic>>();
      final deadline = vectors.firstWhere(
        (vector) => vector['kind'] == 'deadline',
      );
      final input = deadline['input'] as Map<String, dynamic>;
      final broken = {
        ...deadline,
        'input': {
          ...input,
          'deadline': {
            ...input['deadline'] as Map<String, dynamic>,
            'kind': 'weeks',
          },
        },
      };

      expect(
        schema.validate({
          'vectors': [broken],
        }).isValid,
        isFalse,
      );
    });
  });
}
