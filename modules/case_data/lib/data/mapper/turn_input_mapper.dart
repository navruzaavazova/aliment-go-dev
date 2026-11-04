import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/data/dto/answer_dto.dart';
import 'package:case_data/data/dto/create_turn_request.dart';
import 'package:case_data/domain/entities/question_answer.dart';
import 'package:case_data/domain/entities/turn_input.dart';

/// [TurnInput] → тело запуска хода.
extension TurnInputMapper on TurnInput {
  /// [UnsupportedTurnInput] и [ErasedMessageTurnInput] отправить нельзя —
  /// это ошибка вызывающего: экран с таким вводом ход не запускает.
  CreateTurnRequest toRequest() => switch (this) {
    MessageTurnInput(:final message) => CreateTurnRequest.message(message),
    final AnswersTurnInput input => CreateTurnRequest.answers(
      _answers(input.answers),
    ),
    final BlockTurnInput input => _block(input),
    UnsupportedTurnInput() ||
    ErasedMessageTurnInput() => throw ArgumentError.value(
      this,
      'input',
      'Ход с неподдерживаемым вводом не запускается',
    ),
  };

  static CreateTurnRequest _block(BlockTurnInput input) =>
      CreateTurnRequest.block(
        blockId: input.blockId,
        answers: _answers(input.answers),
      );

  static List<AnswerDto> _answers(List<QuestionAnswer> answers) =>
      answers.map(_answer).toList(growable: false);

  static AnswerDto _answer(QuestionAnswer answer) =>
      AnswerDto(questionId: answer.questionId, value: _value(answer.value));

  static Object? _value(AnswerValue value) => switch (value) {
    StringAnswerValue(:final value) => value,
    StringListAnswerValue(:final values) => values,
    FieldsAnswerValue(:final values) => values,
    FollowUpAnswerValue(:final status, :final period) => {
      'status': status,
      'period': period?.toJson(),
    },
    final MonthFollowUpAnswerValue month => {
      'status': month.status,
      'period': month.period?.toJson(),
    },
    DateFollowUpAnswerValue(:final status, :final date) => {
      'status': status,
      'date': const DateOnlyNullableJson().toJson(date),
    },
    TextFollowUpAnswerValue(:final status, :final text) => {
      'status': status,
      'text': text,
    },
    MultiFollowUpAnswerValue(:final values, :final text) => {
      'values': values,
      'text': text,
    },
    NullAnswerValue() => null,
  };
}
