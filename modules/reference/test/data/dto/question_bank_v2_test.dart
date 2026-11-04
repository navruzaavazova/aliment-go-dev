import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:reference/data/dto/question_bank_response.dart';
import 'package:reference/data/mapper/question_bank_mapper.dart';
import 'package:reference/domain/entities/question.dart';

/// Банк `question_bank/v2.json` (AG-0036, D74) — его отдаёт Mockoon:
/// блоки, `show_if` и новые виды раскрытия (AG-0037).
void main() {
  final json = jsonDecode(
    File('../../question_bank/v2.json').readAsStringSync(),
  ) as Map<String, dynamic>;

  test('v2 читается текущим DTO', () {
    final bank = QuestionBankResponse.fromJson(json).toEntity();

    expect(bank.version, 'v2');
    expect(
      bank.questions.map((question) => question.id).toSet(),
      hasLength(bank.questions.length),
    );
  });

  test('раскрытия блоков разобраны, на вопросы блоков можно ответить', () {
    final bank = QuestionBankResponse.fromJson(json).toEntity();

    expect(
      bank['q14_2']?.supportedFollowUp?.kind,
      QuestionFollowUpKind.monthPeriod,
    );
    expect(bank['q15_2']?.supportedFollowUp?.kind, QuestionFollowUpKind.date);
    expect(bank['q15_2']?.supportedFollowUp?.label, 'Дата постановления');
    expect(bank['q13_2']?.supportedFollowUp?.kind, QuestionFollowUpKind.text);
    expect(bank['q13_2']?.supportedFollowUp?.textMaxLength, 300);
    for (final block in bank.blocks) {
      expect(
        bank.questionsOf(block.id).every((q) => q.isAnswerable),
        isTrue,
        reason: block.id,
      );
    }
  });

  test('блоки — по order, show_if разобран', () {
    final bank = QuestionBankResponse.fromJson(json).toEntity();

    expect(bank.blocks, hasLength(12));
    expect(bank.blocks.first.id, 'search');
    expect(
      bank.block('search')?.closedReasonText('not_hiding'),
      'Розыск не требуется.',
    );
    expect(bank['q4_2']?.showIf?.questionId, 'q4_1');
    expect(bank['q4_2']?.showIf?.values, {'no'});
  });

  test('id вопросов блоков — по шаблону q<блок>_<номер>', () {
    final ids = [
      for (final question in json['questions'] as List<dynamic>)
        (question as Map<String, dynamic>)['id'] as String,
    ];

    expect(ids, everyElement(matches(RegExp(r'^q[0-9]+_[0-9]+$'))));
  });

  test('show_if и follow_up ссылаются на вопросы и варианты банка', () {
    final questions = {
      for (final question in json['questions'] as List<dynamic>)
        (question as Map<String, dynamic>)['id'] as String: question,
    };
    List<String> values(String id) => [
      for (final option in questions[id]!['options'] as List<dynamic>)
        (option as Map<String, dynamic>)['value'] as String,
    ];

    for (final question in questions.values) {
      final showIf = question['show_if'] as Map<String, dynamic>?;
      if (showIf != null) {
        final target = showIf['question_id'] as String;
        expect(questions, contains(target), reason: '${question['id']}');
        expect(values(target), containsAll(showIf['values'] as List<dynamic>));
        expect(questions[target]!['block'], question['block']);
      }
      final followUp = question['follow_up'] as Map<String, dynamic>?;
      if (followUp != null) {
        expect(
          values(question['id'] as String),
          contains(followUp['on_value']),
        );
      }
    }
  });

  test('у каждого блока справочника есть вопросы, коды уникальны', () {
    final blocks = [
      for (final block in json['blocks'] as List<dynamic>)
        block as Map<String, dynamic>,
    ];
    final questionBlocks = {
      for (final question in json['questions'] as List<dynamic>)
        (question as Map<String, dynamic>)['block'],
    };

    expect(
      blocks.map((block) => block['id']).toSet(),
      hasLength(blocks.length),
    );
    expect(blocks.map((block) => block['order']), [
      for (var order = 1; order <= blocks.length; order++) order,
    ]);
    for (final block in blocks) {
      expect(questionBlocks, contains(block['id']));
      final codes = [
        for (final reason in block['closed_reasons'] as List<dynamic>)
          (reason as Map<String, dynamic>)['code'],
        for (final checklist in block['checklists'] as List<dynamic>)
          (checklist as Map<String, dynamic>)['id'],
      ];
      expect(codes.toSet(), hasLength(codes.length));
    }
  });
}
