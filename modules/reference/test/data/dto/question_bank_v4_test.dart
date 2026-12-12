import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:reference/data/dto/question_bank_response.dart';
import 'package:reference/data/mapper/question_bank_mapper.dart';
import 'package:reference/domain/entities/question_block.dart';

import '../../support/spec_files.dart';

/// Банк `question_bank/v4.json` (AG-0047, D82) — история, Mockoon отдаёт v5:
/// v3 и тексты клиента по id у блоков — `instructions` и `notes`.
void main() {
  Map<String, dynamic> read(String name) =>
      jsonDecode(specFile('question_bank/$name').readAsStringSync())
          as Map<String, dynamic>;

  final json = read('v4.json');

  test('v4 читается, вопросы — как в v3', () {
    final bank = QuestionBankResponse.fromJson(json).toEntity();
    final v3 = QuestionBankResponse.fromJson(read('v3.json')).toEntity();

    expect(bank.version, 'v4');
    expect(bank.questions, v3.questions);
    expect(bank.blocks.map((block) => block.id), v3.blocks.map((b) => b.id));
  });

  test('инструкции «Ареста»: плашка К-14 и шит обращения в ТУ', () {
    final block = QuestionBankResponse.fromJson(json)
        .toEntity()
        .block('arrest_sale')!;
    final lot = block.instructions.firstWhere((i) => i.id == 'lot_search');
    final request = block.instructions.firstWhere(
      (i) => i.id == 'rosim_request',
    );

    expect(lot.isSheet, isFalse);
    // Как у клиента: двойной пробел и прямые кавычки (SPEC AG-0047 §2).
    expect(lot.text, contains('ТУ Росимущества  своего региона'));
    expect(lot.text, contains('"Маркетплейсы" -> "Купить"'));
    expect(lot.link, 'rosim_regional');

    expect(request.isSheet, isTrue);
    expect(request.title, 'Как подать обращение в ТУ Росимущества');
    expect(request.subtitle, 'В ТУ Росимущества вашего региона');
    expect(request.steps, hasLength(3));
    expect(request.steps[1].quote, contains('{{debtor.full_name|ФИО}}'));
    expect(request.steps[1].quote, contains('{{enforcement.osp.name|ОСП}}'));
    expect(request.steps[1].quote, isNot(contains('«')));
    expect(request.note, startsWith('В любом случае'));
    expect(request.link, 'rosim_regional');
    // Госуслуг в тексте нет (правила клиента §4.5, ⏳ Q76 (3)).
    expect(
      [request.note, for (final step in request.steps) step.text].join(),
      isNot(contains('госуслуг')),
    );
  });

  test('плашки: «Математика сложная?» и административный иск', () {
    final bank = QuestionBankResponse.fromJson(json).toEntity();
    final calc = bank.block('debt_calc')!.notes.single;
    final admin = {
      for (final note in bank.block('admin_claim')!.notes) note.code: note,
    };

    expect(calc.code, 'calc_complex');
    expect(calc.tone, BlockNoteTone.lawyer);
    expect(calc.title, 'Математика сложная?');
    expect(admin.keys, [
      'admin_claim_state_fee',
      'admin_claim_lawyer',
      'pretrial_not_passed',
    ]);
    expect(admin['admin_claim_state_fee']?.tone, BlockNoteTone.neutral);
    expect(admin['admin_claim_state_fee']?.text, contains('\n\n'));
    expect(admin['admin_claim_lawyer']?.tone, BlockNoteTone.lawyer);
    expect(admin['admin_claim_lawyer']?.title, isNull);
    expect(admin['pretrial_not_passed']?.title, 'Досудебный этап не пройден');
  });

  test('id инструкций и кодов плашек уникальны по банку', () {
    final bank = QuestionBankResponse.fromJson(json).toEntity();
    final instructions = [
      for (final block in bank.blocks)
        for (final instruction in block.instructions) instruction.id,
    ];
    final notes = [
      for (final block in bank.blocks)
        for (final note in block.notes) note.code,
    ];

    expect(instructions.toSet(), hasLength(instructions.length));
    expect(notes.toSet(), hasLength(notes.length));
  });
}
