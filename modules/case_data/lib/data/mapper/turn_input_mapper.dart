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
    AnswersTurnInput(:final answers) => CreateTurnRequest.answers(
      answers.map(_answer).toList(growable: false),
    ),
    UnsupportedTurnInput() ||
    ErasedMessageTurnInput() => throw ArgumentError.value(
      this,
      'input',
      'Ход с неподдерживаемым вводом не запускается',
    ),
  };

  static AnswerDto _answer(QuestionAnswer answer) => AnswerDto(
    questionId: answer.questionId,
    value: switch (answer.value) {
      StringAnswerValue(:final value) => value,
      StringListAnswerValue(:final values) => values,
      FieldsAnswerValue(:final values) => values,
      FollowUpAnswerValue(:final status, :final period) => {
        'status': status,
        'period': period?.toJson(),
      },
      NullAnswerValue() => null,
    },
  );
}
