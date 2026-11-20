import 'package:flutter_test/flutter_test.dart';
import 'package:reference/data/dto/question_bank_response.dart';
import 'package:reference/data/mapper/question_bank_mapper.dart';
import 'package:reference/domain/entities/question_block.dart';

import '../../support/question_bank_fixture.dart';

/// Маппер банка: инструкции и плашки блоков (D82).
void main() {
  Map<String, dynamic> withBlock(Map<String, dynamic> block) => {
    ...questionBankBlocksJson,
    'blocks': [block],
  };

  test('кэш до AG-0047 без instructions и notes — пусто, без ошибки', () {
    final bank = QuestionBankResponse.fromJson(questionBankBlocksJson)
        .toEntity();

    for (final block in bank.blocks) {
      expect(block.instructions, isEmpty, reason: block.id);
      expect(block.notes, isEmpty, reason: block.id);
    }
  });

  test('инструкция: шаги с цитатой, совет и сайт; без шагов — плашка', () {
    final block = QuestionBankResponse.fromJson(
      withBlock({
        'id': 'arrest_sale',
        'title': 'Арест',
        'hint': '…',
        'order': 1,
        'closed_reasons': <Object>[],
        'checklists': <Object>[],
        'instructions': [
          {'id': 'lot', 'title': 'Лот', 'text': 'Зайдите на сайт.'},
          {
            'id': 'request',
            'title': 'Как подать',
            'subtitle': 'В ТУ',
            'steps': [
              {'text': 'Откройте сайт.'},
              {
                'text': 'Вставьте:',
                'quote': 'Прошу ({{debtor.full_name|ФИО}})',
              },
            ],
            'note': 'Ответ — на почту',
            'link': 'rosim_regional',
          },
        ],
      }),
    ).toEntity().blocks.single;

    expect(
      block.instructions.first,
      BlockInstruction(id: 'lot', title: 'Лот', text: 'Зайдите на сайт.'),
    );
    expect(block.instructions.first.isSheet, isFalse);
    expect(
      block.instructions.last,
      BlockInstruction(
        id: 'request',
        title: 'Как подать',
        subtitle: 'В ТУ',
        steps: const [
          BlockInstructionStep(text: 'Откройте сайт.'),
          BlockInstructionStep(
            text: 'Вставьте:',
            quote: 'Прошу ({{debtor.full_name|ФИО}})',
          ),
        ],
        note: 'Ответ — на почту',
        link: 'rosim_regional',
      ),
    );
    expect(block.instructions.last.isSheet, isTrue);
  });

  test('плашки: тон из банка, незнакомый — нейтральный', () {
    final block = QuestionBankResponse.fromJson(
      withBlock({
        'id': 'debt_calc',
        'title': 'Расчёт',
        'hint': '…',
        'order': 1,
        'closed_reasons': <Object>[],
        'checklists': <Object>[],
        'notes': [
          {
            'code': 'calc_complex',
            'tone': 'lawyer',
            'title': 'Математика сложная?',
            'text': 'Обратитесь к юристу.',
          },
          {'code': 'other', 'tone': 'loud', 'text': 'Справка.'},
        ],
      }),
    ).toEntity().blocks.single;

    expect(block.notes, const [
      BlockNote(
        code: 'calc_complex',
        tone: BlockNoteTone.lawyer,
        title: 'Математика сложная?',
        text: 'Обратитесь к юристу.',
      ),
      BlockNote(code: 'other', tone: BlockNoteTone.neutral, text: 'Справка.'),
    ]);
  });

  test('toJson → fromJson сохраняет инструкции и плашки (формат кэша)', () {
    final dto = QuestionBankResponse.fromJson(
      withBlock({
        'id': 'debt_calc',
        'title': 'Расчёт',
        'hint': '…',
        'order': 1,
        'closed_reasons': <Object>[],
        'checklists': <Object>[],
        'instructions': [
          {
            'id': 'request',
            'title': 'Как подать',
            'steps': [
              {'text': 'Шаг', 'quote': 'Цитата'},
            ],
            'link': 'rosim_regional',
          },
        ],
        'notes': [
          {'code': 'calc_complex', 'tone': 'lawyer', 'text': 'Юрист.'},
        ],
      }),
    );

    expect(
      QuestionBankResponse.fromJson(dto.toJson()).toEntity(),
      dto.toEntity(),
    );
  });
}
