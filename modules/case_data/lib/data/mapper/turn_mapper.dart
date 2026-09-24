import 'package:case_data/data/dto/turn_response.dart';
import 'package:case_data/domain/entities/question_answer.dart';
import 'package:case_data/domain/entities/turn.dart';
import 'package:case_data/domain/entities/turn_input.dart';
import 'package:case_data/domain/entities/turn_result.dart';

/// `TurnResponse` → [Turn].
extension TurnMapper on TurnResponse {
  Turn toEntity() => Turn(
    id: id,
    caseId: caseId,
    status: status,
    input: _input(),
    createdAt: createdAt,
    stage: stage,
    failureCode: failure?.code,
    result: _result(),
  );

  /// `TurnRequest` — `oneOf`: ход с ситуацией (`message`) либо ход с ответами
  /// на вопросы (`answers`). Незнакомый вариант и ответы формы, которой клиент
  /// не отправляет (число, период), — [UnsupportedTurnInput]: повторить такой
  /// ход один в один клиент не может.
  TurnInput _input() {
    final message = input['message'];
    if (message is String) return MessageTurnInput(message);

    final answers = input['answers'];
    if (answers is! List || answers.isEmpty) {
      return const UnsupportedTurnInput();
    }

    final parsed = <QuestionAnswer>[];
    for (final answer in answers) {
      // `value` обязателен: `null` — это «Не знаю», а не отсутствие ключа.
      if (answer is! Map || !answer.containsKey('value')) {
        return const UnsupportedTurnInput();
      }
      final questionId = answer['question_id'];
      final value = _answerValue(answer['value']);
      if (questionId is! String || value == null) {
        return const UnsupportedTurnInput();
      }
      parsed.add(QuestionAnswer(questionId: questionId, value: value));
    }

    return AnswersTurnInput(List.unmodifiable(parsed));
  }

  /// `AnswerValue` → домен; форма, которой клиент не отправляет, — `null`.
  static AnswerValue? _answerValue(Object? value) => switch (value) {
    null => const NullAnswerValue(),
    final String value => StringAnswerValue(value),
    final List<Object?> values when values.every((v) => v is String) =>
      StringListAnswerValue(List.unmodifiable(values.cast<String>())),
    _ => null,
  };

  /// `TurnResult` — `oneOf` с дискриминатором `status`. Разобран только
  /// `need_info`; `ready`, `stop`, незнакомый вариант и `need_info`
  /// не по схеме — [UnsupportedTurnResult]: экран ведёт к делу, а не падает.
  TurnResult? _result() {
    final result = this.result;
    if (result == null) return null;

    if (result['status'] != _needInfo) return const UnsupportedTurnResult();

    final round = result['round'];
    final questions = result['questions'];
    final reason = result['reason'];

    if (round is! int || questions is! List || reason is! String) {
      return const UnsupportedTurnResult();
    }

    final questionIds = questions.whereType<String>().toList(growable: false);
    if (questionIds.length != questions.length) {
      return const UnsupportedTurnResult();
    }

    return NeedInfoTurnResult(
      round: round,
      questionIds: questionIds,
      reason: reason,
    );
  }

  static const _needInfo = 'need_info';
}
