import 'package:case_data/case_data.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:turn/domain/entities/answer_choice.dart';
import 'package:turn/domain/services/block_choice_from_facts.dart';

import '../../support/block_fixture.dart';

const _fromMarchToToday = AnswerPeriodDraft(from: '03.2024', toToday: true);

void main() {
  final wanted = fixtureBlockBank['q4_1']!;
  final penalty = fixtureBlockBank['q14_2']!;
  final liable = fixtureBlockBank['q15_2']!;
  final errors = fixtureBlockBank['q13_2']!;

  RawFacts facts(Map<String, Object?> json) => RawFacts(json);

  group('BlockChoiceFromFacts — «Пройти заново» и отметка', () {
    test('single — вариант; не из вариантов — без ответа', () {
      expect(
        BlockChoiceFromFacts.of(
          wanted,
          facts({
            'debtor_profile': {'wanted': 'yes'},
          }),
        ),
        const AnswerChoice.values({'yes'}),
      );
      expect(
        BlockChoiceFromFacts.of(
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
        BlockChoiceFromFacts.of(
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
        BlockChoiceFromFacts.of(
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
        BlockChoiceFromFacts.of(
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
        BlockChoiceFromFacts.of(
          penalty,
          facts({
            'liability': {'penalty_claimed': 'yes'},
          }),
        ),
        isNull,
      );
    });
  });

  group('selectedValues — выбор хода для show_if', () {
    test('«Не знаю» анкеты зависимые не открывает — без значений', () {
      expect(
        const {
          'q4_1': AnswerChoice.values({'no'}),
          'q4_2': AnswerChoice.unknown(),
        }.selectedValues,
        {
          'q4_1': {'no'},
          'q4_2': <String>{},
        },
      );
    });
  });
}
