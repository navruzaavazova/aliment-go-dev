import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:reference/data/dto/question_bank_response.dart';
import 'package:reference/data/mapper/question_bank_mapper.dart';
import 'package:reference/domain/entities/question.dart';

import '../../support/spec_files.dart';

/// Банк `question_bank/v3.json` (AG-0043, D75) — история, Mockoon отдаёт v4:
/// блоки, `show_if`, виды раскрытия (AG-0037) и вопросы `on_reply`.
void main() {
  final json = jsonDecode(
    specFile('question_bank/v3.json').readAsStringSync(),
  ) as Map<String, dynamic>;

  test('v3 читается текущим DTO', () {
    final bank = QuestionBankResponse.fromJson(json).toEntity();

    expect(bank.version, 'v3');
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
    expect(bank['q12_4']?.supportedFollowUp?.kind, QuestionFollowUpKind.date);
    expect(
      bank['q12_4']?.supportedFollowUp?.label,
      'Дата получения уведомления',
    );
    expect(bank['q22_3']?.supportedFollowUp?.kind, QuestionFollowUpKind.date);
    expect(bank['q22_3']?.supportedFollowUp?.label, 'Дата получения ответа');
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

  test('правки v3 по ответам 16.11 (D75)', () {
    final bank = QuestionBankResponse.fromJson(json).toEntity();

    expect(bank.block('search')?.title, 'Розыск должника');
    expect(
      bank.block('uk_157')?.closedReasonText('no_grounds'),
      'Нет оснований для привлечения.',
    );
    expect(
      bank.block('admin_claim')?.checklists.single.items.last,
      'Квитанция об оплате госпошлины',
    );

    // К-28, К-33: без даты; q16_1 — в status, не объектом.
    expect(bank['q15_2']?.followUp, isNull);
    expect(bank['q16_1']?.followUp, isNull);
    expect(bank['q16_1']?.field, 'liability.administrative.status');

    // «Не знаю» — только там, где его дала клиент.
    List<String>? values(String id) =>
        bank[id]?.options.map((option) => option.value).toList();
    expect(values('q15_2'), ['yes', 'no', 'unknown']);
    expect(values('q16_1'), ['yes', 'no']);
    expect(values('q16_2'), ['yes', 'no']);
    expect(values('q16_3'), ['yes', 'no']);
    expect(values('q16_4'), ['yes', 'no', 'unknown']);

    for (final id in ['q16_5', 'q16_6']) {
      expect(bank[id]?.showIf?.questionId, 'q16_4', reason: id);
      expect(bank[id]?.showIf?.values, {'yes'}, reason: id);
    }

    expect(
      [
        for (final question in bank.questions)
          if (question.onReply) question.id,
      ],
      ['q12_5', 'q12_6'],
    );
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
