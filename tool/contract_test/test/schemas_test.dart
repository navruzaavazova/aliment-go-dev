import 'package:test/test.dart';

import 'support/contract_files.dart';

/// Схемы `contract/` — JSON Schema 2020-12 и компилируются вместе
/// со ссылками на соседние файлы (D88).
void main() {
  final schemas = contractFiles('.schema.json');

  test('в contract/ шесть корневых схем и две схемы данных', () {
    expect(schemas.map(relative), [
      'contract/calendar/calendar.schema.json',
      'contract/catalog_item.schema.json',
      'contract/facts.schema.json',
      'contract/plan.schema.json',
      'contract/question.schema.json',
      'contract/turn_request.schema.json',
      'contract/turn_result.schema.json',
      'contract/vectors/deadlines.schema.json',
    ]);
  });

  for (final file in schemas) {
    test('${relative(file)} — 2020-12, компилируется', () {
      final document = readDocument(file)! as Map<String, dynamic>;

      expect(
        document[r'$schema'],
        'https://json-schema.org/draft/2020-12/schema',
      );
      expect(document['title'], isA<String>());
      expect(() => schemaOf(file), returnsNormally);
    });
  }

  group('валидатор работает, ссылки между файлами разрешаются', () {
    test('Facts: schema_version обязателен', () {
      final facts = schemaOf(contractFiles('facts.schema.json').single);

      expect(facts.validate({'schema_version': 1}).isValid, isTrue);
      expect(facts.validate(<String, dynamic>{}).isValid, isFalse);
    });

    test('Facts: template_id подачи — по TemplateId из catalog_item', () {
      final facts = schemaOf(contractFiles('facts.schema.json').single);
      Map<String, dynamic> withTemplate(String templateId) => {
        'schema_version': 1,
        'submissions': [
          {
            'template_id': templateId,
            'submitted_at': '2026-11-02',
            'channel': 'in_person',
          },
        ],
      };

      expect(
        facts.validate(withTemplate('req_ip_status_info')).isValid,
        isTrue,
      );
      expect(facts.validate(withTemplate('Не id')).isValid, isFalse);
    });

    test('TurnResult модели: у ready — PlanContent, без полей бэкенда', () {
      final turnResult = schemaOf(
        contractFiles('turn_result.schema.json').single,
      );
      final ready = {
        'status': 'ready',
        'gist': null,
        'plan': {
          'algorithm': 'no_action',
          'summary': 'Действий не требуется.',
          'assumptions': <String>[],
          'warnings': <Object>[],
          'steps': <Object>[],
          'documents': <Object>[],
        },
      };

      expect(
        turnResult.validate(ready).isValid,
        isTrue,
        reason: '${turnResult.validate(ready).errors}',
      );
      expect(turnResult.validate({'status': 'unknown'}).isValid, isFalse);
    });
  });
}
