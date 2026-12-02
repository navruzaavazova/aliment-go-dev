import 'package:reference/data/dto/question_bank_response.dart';
import 'package:reference/domain/entities/question.dart';
import 'package:reference/domain/entities/question_bank.dart';
import 'package:reference/domain/entities/question_block.dart';

/// `QuestionBankResponse` → [QuestionBank].
extension QuestionBankMapper on QuestionBankResponse {
  QuestionBank toEntity() => QuestionBank(
    version: version,
    questions: questions.map(_question).toList(growable: false),
    blocks: [
      for (final block in blocks ?? const <QuestionBlockDto>[]) _block(block),
    ],
  );

  static QuestionBlock _block(QuestionBlockDto dto) => QuestionBlock(
    id: dto.id,
    title: dto.title,
    hint: dto.hint,
    order: dto.order,
    closedReasons: [
      for (final reason in dto.closedReasons)
        BlockClosedReason(code: reason.code, text: reason.text),
    ],
    checklists: [
      for (final checklist in dto.checklists)
        BlockChecklist(id: checklist.id, items: checklist.items),
    ],
    instructions: [
      for (final instruction in dto.instructions)
        BlockInstruction(
          id: instruction.id,
          title: instruction.title,
          subtitle: instruction.subtitle,
          text: instruction.text,
          steps: [
            for (final step in instruction.steps)
              BlockInstructionStep(text: step.text, quote: step.quote),
          ],
          note: instruction.note,
          link: instruction.link,
        ),
    ],
    notes: [
      for (final note in dto.notes)
        BlockNote(
          code: note.code,
          // Незнакомый вид — нейтральная справка: текст клиента не теряем.
          tone: note.tone == BlockNoteTone.unknown
              ? BlockNoteTone.neutral
              : note.tone,
          title: note.title,
          text: note.text,
        ),
    ],
  );

  static Question _question(QuestionDto dto) => Question(
    id: dto.id,
    block: dto.block,
    text: dto.text,
    type: dto.type,
    options: [
      for (final option in dto.options)
        QuestionOption(
          value: option.value,
          label: option.label,
          exclusive: option.exclusive,
        ),
    ],
    field: dto.field,
    fields: [
      for (final field in dto.fields)
        QuestionField(
          key: field.key,
          label: field.label,
          required: field.required,
        ),
    ],
    followUp: switch (dto.followUp) {
      final followUp? => QuestionFollowUp(
        onValue: followUp.onValue,
        kind: followUp.type,
        label: followUp.label,
        maxLength: followUp.maxLength,
      ),
      null => null,
    },
    showIf: switch (dto.showIf) {
      final showIf? => QuestionShowIf(
        questionId: showIf.questionId,
        values: showIf.values,
      ),
      null => null,
    },
    onReply: dto.askWhen == 'on_reply',
    onDemand: dto.askWhen == 'on_demand',
  );
}
