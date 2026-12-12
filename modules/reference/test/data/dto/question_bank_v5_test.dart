import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:reference/data/dto/question_bank_response.dart';
import 'package:reference/data/mapper/question_bank_mapper.dart';
import 'package:reference/domain/entities/question.dart';

import '../../support/spec_files.dart';

/// Банк `question_bank/v5.json` (AG-0054, D89) — его отдаёт Mockoon: v4,
/// вопросы «по кнопке шага» (`on_demand`) и тексты клиента 27.11.
void main() {
  final json = jsonDecode(
    specFile('question_bank/v5.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final bank = QuestionBankResponse.fromJson(json).toEntity();

  test('v5 читается, id вопросов уникальны, q16_4 убран', () {
    expect(bank.version, 'v5');
    expect(
      bank.questions.map((question) => question.id).toSet(),
      hasLength(bank.questions.length),
    );
    expect(bank['q16_4'], isNull);
  });

  test(
    'on_demand — опросник «Ареста», отметка 157 УК, «Получил определение»',
    () {
      expect(
        {
          for (final question in bank.questions)
            if (question.onDemand) question.id,
        },
        {
          'q12_7',
          'q12_8',
          'q12_5',
          'q12_9',
          'q16_7',
          'q16_5',
          'q16_6',
          'q15_3',
        },
      );
      expect(
        {
          for (final question in bank.questions)
            if (question.onReply) question.id,
        },
        {'q12_6'},
      );
    },
  );

  test('опросник «Ареста» — цепочка show_if и порядок в блоке', () {
    String? target(String id) => bank[id]?.showIf?.questionId;

    expect(target('q12_8'), 'q12_7');
    expect(target('q12_5'), 'q12_8');
    expect(target('q12_9'), 'q12_8');
    expect(target('q12_3'), 'q12_9');
    expect(target('q12_4'), 'q12_3');
    expect(bank['q12_3']?.onDemand, isFalse);
    expect(bank.questionsOf('arrest_sale').map((question) => question.id), [
      'q12_1',
      'q12_2',
      'q12_7',
      'q12_8',
      'q12_5',
      'q12_9',
      'q12_3',
      'q12_4',
      'q12_6',
    ]);
    expect(bank['q12_7']?.supportedFollowUp?.kind, QuestionFollowUpKind.date);
    expect(bank['q12_8']?.supportedFollowUp?.kind, QuestionFollowUpKind.date);
  });

  test(
    '157 УК: q16_5 и q16_6 — под q16_7 = sentenced, «Не знаю» у наказания',
    () {
      expect(bank['q16_7']?.options.map((option) => option.value), [
        'refused',
        'case_opened',
        'sentenced',
        'no_reply',
        'unknown',
      ]);
      for (final id in ['q16_5', 'q16_6']) {
        expect(bank[id]?.showIf?.questionId, 'q16_7', reason: id);
        expect(bank[id]?.showIf?.values, ['sentenced'], reason: id);
      }
      expect(
        bank['q16_5']?.options.map((option) => option.value),
        contains('unknown'),
      );
    },
  );

  test('плашки 27.11 — в notes своих блоков', () {
    Set<String> codes(String blockId) => {
      for (final note in bank.block(blockId)!.notes) note.code,
    };

    expect(codes('koap_5_35_1'), contains('debtor_liable'));
    expect(
      codes('uk_157'),
      containsAll([
        'submit_hint',
        'uk157_court_better',
        'uk157_court_lawyer',
        'uk157_inaction_lawyer',
        'uk157_unknown',
      ]),
    );
    expect(
      codes('arrest_sale'),
      containsAll(['submit_hint', 'not_expired_yet']),
    );
    expect(
      codes('admin_claim'),
      containsAll(['overdue_motion', 'inaction_no_limit']),
    );
    // Плашка сроков 157 УК — без «13» (ответ 27.11 п. 6).
    final hint = bank
        .block('uk_157')!
        .notes
        .firstWhere((note) => note.code == 'submit_hint');
    expect(hint.text, isNot(contains('13')));
  });

  test('на все вопросы блоков можно ответить', () {
    for (final block in bank.blocks) {
      expect(
        bank.questionsOf(block.id).every((q) => q.isAnswerable),
        isTrue,
        reason: block.id,
      );
    }
  });
}
