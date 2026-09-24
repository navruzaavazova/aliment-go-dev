import 'package:case_data/data/dto/turn_response.dart';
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
  /// на вопросы. Второй вариант клиент этой версии повторить не умеет
  /// (AG-0014), поэтому он и всё незнакомое — [UnsupportedTurnInput].
  TurnInput _input() {
    final message = input['message'];

    return message is String
        ? MessageTurnInput(message)
        : const UnsupportedTurnInput();
  }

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
