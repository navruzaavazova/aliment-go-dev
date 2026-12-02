import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:reference/data/dto/question_bank_response.dart';
import 'package:reference/data/mapper/question_bank_mapper.dart';
import 'package:turn/domain/services/block_question_rules.dart';

/// Шаги-отметки на банке `question_bank/v5.json`, который отдаёт Mockoon
/// (D89): набор вопросов — в лимите хода блока (6 ответов, `TurnRequest`).
/// Вход в блок на банке v5 — в тестах `LoadQuestionRoundUseCase`.
void main() {
  final bank = QuestionBankResponse.fromJson(
    jsonDecode(File('../../question_bank/v5.json').readAsStringSync())
        as Map<String, dynamic>,
  ).toEntity();

  const asks = {
    'arrest_sale': ['q12_7'],
    'uk_157': ['q16_7'],
    'koap_5_35_1': ['q15_3'],
  };

  for (final MapEntry(key: blockId, value: ask) in asks.entries) {
    test('$blockId: отметка $ask — не больше 6 вопросов', () {
      final set = BlockQuestionRules.askSet(bank.questionsOf(blockId), ask);

      expect(set, isNotEmpty);
      expect(set.length, lessThanOrEqualTo(6));
    });
  }

  test('опросник «Ареста» — шесть вопросов, по порядку', () {
    expect(
      BlockQuestionRules.askSet(bank.questionsOf('arrest_sale'), const [
        'q12_7',
      ]).map((question) => question.id),
      ['q12_7', 'q12_8', 'q12_5', 'q12_9', 'q12_3', 'q12_4'],
    );
  });
}
