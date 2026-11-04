import 'package:case_data/case_data.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reference/reference.dart';
import 'package:turn/domain/entities/answer_choice.dart';
import 'package:turn/domain/services/block_question_rules.dart';

import '../../support/block_fixture.dart';

const _fromMarchToToday = AnswerPeriodDraft(from: '03.2024', toToday: true);

void main() {
  final wanted = fixtureBlockBank['q4_1']!;
  final penalty = fixtureBlockBank['q14_2']!;
  final liable = fixtureBlockBank['q15_2']!;
  final errors = fixtureBlockBank['q13_2']!;

  RawFacts facts(Map<String, Object?> json) => RawFacts(json);

  group('isAnsweredInFacts (architecture §7.4, правило 1)', () {
    test('строка из вариантов вопроса — отвечен', () {
      expect(
        BlockQuestionRules.isAnsweredInFacts(
          wanted,
          facts({
            'debtor_profile': {'wanted': 'no'},
          }),
        ),
        isTrue,
      );
    });

    test('значение не из вариантов (unknown из S4.6) — задаётся', () {
      expect(
        BlockQuestionRules.isAnsweredInFacts(
          wanted,
          facts({
            'debtor_profile': {'wanted': 'unknown'},
          }),
        ),
        isFalse,
      );
    });

    test('нет поля или null — задаётся', () {
      expect(
        BlockQuestionRules.isAnsweredInFacts(wanted, RawFacts.empty),
        isFalse,
      );
      expect(
        BlockQuestionRules.isAnsweredInFacts(
          wanted,
          facts({
            'debtor_profile': {'wanted': null},
          }),
        ),
        isFalse,
      );
    });

    test('объект — по status', () {
      expect(
        BlockQuestionRules.isAnsweredInFacts(
          penalty,
          facts({
            'liability': {
              'penalty_claimed': {'status': 'no', 'period': null},
            },
          }),
        ),
        isTrue,
      );
    });

    test('multi — каждый элемент из вариантов; [] без exclusive — нет', () {
      RawFacts errorsFacts(Object value) => facts({
        'blocks': {
          'debt_calc': {'errors': value},
        },
      });

      expect(
        BlockQuestionRules.isAnsweredInFacts(errors, errorsFacts(['other'])),
        isTrue,
      );
      expect(
        BlockQuestionRules.isAnsweredInFacts(
          errors,
          errorsFacts({
            'values': ['arithmetic'],
            'text': null,
          }),
        ),
        isTrue,
      );
      expect(
        BlockQuestionRules.isAnsweredInFacts(errors, errorsFacts(['typo'])),
        isFalse,
      );
      expect(
        BlockQuestionRules.isAnsweredInFacts(errors, errorsFacts(<String>[])),
        isFalse,
      );
    });
  });

  group('visibleQuestions (правило 2)', () {
    final questions = [wanted, fixtureHidingSigns];

    test('целевой отвечен подходящим — зависимый виден', () {
      expect(
        BlockQuestionRules.visibleQuestions(questions, const {
          'q4_1': AnswerChoice.values({'no'}),
        }),
        questions,
      );
    });

    test('целевой без ответа, другим или «Не знаю» — зависимый скрыт', () {
      for (final choices in <Map<String, AnswerChoice>>[
        const {},
        const {
          'q4_1': AnswerChoice.values({'yes'}),
        },
        const {'q4_1': AnswerChoice.unknown()},
      ]) {
        expect(BlockQuestionRules.visibleQuestions(questions, choices), [
          wanted,
        ]);
      }
    });

    test('целевой отброшен как отвеченный — условие по facts', () {
      expect(
        BlockQuestionRules.visibleQuestions(
          [fixtureHidingSigns],
          const {},
          answeredInFacts: const {
            'q4_1': {'no'},
          },
        ),
        [fixtureHidingSigns],
      );
      expect(
        BlockQuestionRules.visibleQuestions(
          [fixtureHidingSigns],
          const {},
          answeredInFacts: const {
            'q4_1': {'yes'},
          },
        ),
        isEmpty,
      );
    });

    test('целевого нет нигде — зависимый скрыт', () {
      expect(
        BlockQuestionRules.visibleQuestions([fixtureHidingSigns], const {}),
        isEmpty,
      );
    });

    test('целевой скрыт сам — зависимый скрыт тоже', () {
      final third = Question(
        id: 'q4_3',
        block: 'search',
        text: 'Третий',
        type: QuestionType.single,
        options: const [QuestionOption(value: 'self_hiding', label: 'Да')],
        field: 'blocks.search.third',
        showIf: QuestionShowIf(
          questionId: 'q4_2',
          values: const ['self_hiding'],
        ),
      );

      expect(
        BlockQuestionRules.visibleQuestions(
          [wanted, fixtureHidingSigns, third],
          const {
            'q4_1': AnswerChoice.values({'yes'}),
            'q4_2': AnswerChoice.values({'self_hiding'}),
          },
        ),
        [wanted],
      );
    });
  });

  group('choiceFromFacts — «Пройти заново»', () {
    test('single — вариант; не из вариантов — без ответа', () {
      expect(
        BlockQuestionRules.choiceFromFacts(
          wanted,
          facts({
            'debtor_profile': {'wanted': 'yes'},
          }),
        ),
        const AnswerChoice.values({'yes'}),
      );
      expect(
        BlockQuestionRules.choiceFromFacts(
          wanted,
          facts({
            'debtor_profile': {'wanted': 'unknown'},
          }),
        ),
        isNull,
      );
    });

    test('дата — как вводят, дд.мм.гггг', () {
      expect(
        BlockQuestionRules.choiceFromFacts(
          liable,
          facts({
            'blocks': {
              'koap_5_35_1': {
                'liable_last_year': {'status': 'yes', 'date': '2026-03-04'},
              },
            },
          }),
        ),
        const AnswerChoice.values({'yes'}, date: '04.03.2026'),
      );
    });

    test('месяц и год — мм.гггг, to_month null — «По сегодня»', () {
      expect(
        BlockQuestionRules.choiceFromFacts(
          penalty,
          facts({
            'liability': {
              'penalty_claimed': {
                'status': 'yes',
                'period': {'from_month': '2024-03', 'to_month': null},
              },
            },
          }),
        ),
        const AnswerChoice.values({'yes'}, period: _fromMarchToToday),
      );
    });

    test('multi с текстом — варианты и текст', () {
      expect(
        BlockQuestionRules.choiceFromFacts(
          errors,
          facts({
            'blocks': {
              'debt_calc': {
                'errors': {
                  'values': ['other'],
                  'text': 'Не учли платёж',
                },
              },
            },
          }),
        ),
        AnswerChoice.withText({'other'}, 'Не учли платёж'),
      );
    });

    test('чужая форма — без ответа, данные в деле целы', () {
      expect(
        BlockQuestionRules.choiceFromFacts(
          penalty,
          facts({
            'liability': {'penalty_claimed': 'yes'},
          }),
        ),
        isNull,
      );
    });
  });
}
