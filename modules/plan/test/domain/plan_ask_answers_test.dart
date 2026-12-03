import 'dart:convert';
import 'dart:io';

import 'package:case_data/case_data.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plan/domain/entities/plan_screen_data.dart';
import 'package:plan/domain/plan_ask_answers.dart';
import 'package:reference/data/dto/question_bank_response.dart';
import 'package:reference/data/mapper/question_bank_mapper.dart';

/// «Вы отметили» на шаге-отметке (AG-0054, SPEC §1) на банке
/// `question_bank/v5.json`, который отдаёт Mockoon.
void main() {
  final bank = QuestionBankResponse.fromJson(
    jsonDecode(File('../../question_bank/v5.json').readAsStringSync())
        as Map<String, dynamic>,
  ).toEntity();

  List<PlanAskAnswer> answersOf(
    String blockId,
    List<String> ask,
    Map<String, Object?> blockFacts,
  ) => PlanAskAnswers.of(
    bank: bank,
    blockId: blockId,
    ask: ask,
    facts: RawFacts({
      'blocks': {blockId: blockFacts},
    }),
  );

  group('«Арест»: опросник', () {
    test('арест с датой и «Оценка — Нет» — две строки, дата отдельно', () {
      expect(
        answersOf(
          'arrest_sale',
          const ['q12_7'],
          const {
            'arrest_imposed': {'status': 'yes', 'date': '2026-11-14'},
            'appraisal_done': {'status': 'no', 'date': null},
            'appraisal_agreed': null,
            'auction_transferred': null,
          },
        ),
        [
          PlanAskAnswer(
            question: 'Арест наложен?',
            option: 'Да',
            dateLabel: 'Дата наложения ареста',
            date: DateTime(2026, 11, 14),
          ),
          const PlanAskAnswer(question: 'Оценка проведена?', option: 'Нет'),
        ],
      );
    });

    test('«Да» без даты — подпись варианта, без точки', () {
      expect(
        answersOf(
          'arrest_sale',
          const ['q12_7'],
          const {
            'arrest_imposed': {'status': 'yes', 'date': null},
          },
        ),
        const [PlanAskAnswer(question: 'Арест наложен?', option: 'Да')],
      );
    });

    test('ответ, скрытый по show_if (устаревший в facts), — не строка', () {
      expect(
        answersOf(
          'arrest_sale',
          const ['q12_7'],
          const {
            'arrest_imposed': {'status': 'no', 'date': null},
            'auction_transferred': 'yes',
          },
        ).map((answer) => answer.question),
        ['Арест наложен?'],
      );
    });

    test('ничего не отмечено — пусто («Отметить»)', () {
      expect(answersOf('arrest_sale', const ['q12_7'], const {}), isEmpty);
    });
  });

  group('157 УК: «Отметьте, что пришло»', () {
    test('«Не знаю» — обычный вариант блока', () {
      expect(
        answersOf('uk_157', const ['q16_7'], const {'outcome': 'unknown'}),
        const [
          PlanAskAnswer(question: 'Отметьте, что пришло', option: 'Не знаю'),
        ],
      );
    });

    test('приговор — с зависимыми, в порядке банка', () {
      expect(
        answersOf(
          'uk_157',
          const ['q16_7'],
          const {
            'outcome': 'sentenced',
            'punishment': 'forced_labor',
            'unpaid_after_sentence': 'yes',
          },
        ).map((answer) => (answer.question, answer.option)),
        [
          ('Отметьте, что пришло', 'Приговор вступил в силу'),
          ('Какое наказание?', 'Принудительные работы'),
          ('После осуждения должник снова не платит 3 месяца и более?', 'Да'),
        ],
      );
    });
  });

  group('5.35.1: «Получил определение»', () {
    test('«Да» без даты — без подсказки «— укажите дату» (03.12)', () {
      expect(
        answersOf(
          'koap_5_35_1',
          const ['q15_3'],
          const {
            'ruling_received': {'status': 'yes', 'date': null},
          },
        ),
        const [
          PlanAskAnswer(
            question: 'Пристав вынес определение по КоАП?',
            option: 'Да, получил(а)',
          ),
        ],
      );
    });

    test('«Да» с датой — подпись даты и дата', () {
      expect(
        answersOf(
          'koap_5_35_1',
          const ['q15_3'],
          const {
            'ruling_received': {'status': 'yes', 'date': '2026-11-27'},
          },
        ),
        [
          PlanAskAnswer(
            question: 'Пристав вынес определение по КоАП?',
            option: 'Да, получил(а)',
            dateLabel: 'Дата получения определения',
            date: DateTime(2026, 11, 27),
          ),
        ],
      );
    });

    test('«Нет» — подпись варианта без точки', () {
      expect(
        answersOf(
          'koap_5_35_1',
          const ['q15_3'],
          const {
            'ruling_received': {'status': 'no', 'date': null},
          },
        ).single.option,
        'Нет, ещё не получал(а)',
      );
    });
  });

  test('вопросов ask нет в блоке банка — пусто', () {
    expect(
      answersOf(
        'arrest_sale',
        const ['q99_1'],
        const {
          'arrest_imposed': {'status': 'yes', 'date': null},
        },
      ),
      isEmpty,
    );
  });
}
