import 'package:reference/data/dto/question_bank_response.dart';
import 'package:reference/domain/entities/question.dart';
import 'package:reference/domain/entities/question_bank.dart';

/// `QuestionBankResponse` → [QuestionBank].
extension QuestionBankMapper on QuestionBankResponse {
  QuestionBank toEntity() => QuestionBank(
    version: version,
    questions: questions.map(_question).toList(growable: false),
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
      ),
      null => null,
    },
  );
}
