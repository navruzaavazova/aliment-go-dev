import 'package:case_data/data/dto/turn_response.dart';
import 'package:case_data/domain/entities/turn.dart';
import 'package:case_data/domain/entities/turn_input.dart';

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
}
