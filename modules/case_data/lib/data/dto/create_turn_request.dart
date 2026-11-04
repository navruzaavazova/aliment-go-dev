import 'package:case_data/data/dto/answer_dto.dart';
import 'package:json_annotation/json_annotation.dart';

part 'create_turn_request.g.dart';

/// Тело `POST /cases/{case_id}/turns` — схема `TurnRequest`, `oneOf`:
/// [message], [answers] или [blockId] с [answers] (D74); лишних полей
/// в JSON нет.
@JsonSerializable(
  createFactory: false,
  includeIfNull: false,
  explicitToJson: true,
)
class CreateTurnRequest {
  /// Ход с S5.
  const CreateTurnRequest.message(String this.message)
    : answers = null,
      blockId = null;

  /// Ход с S7.
  const CreateTurnRequest.answers(List<AnswerDto> this.answers)
    : message = null,
      blockId = null;

  /// Ход спецблока (D74): [answers] может быть пустым.
  const CreateTurnRequest.block({
    required String this.blockId,
    required List<AnswerDto> this.answers,
  }) : message = null;

  /// `x-pii`: в логи не пишется (D49, ⏳ Q22).
  final String? message;

  @JsonKey(name: 'block_id')
  final String? blockId;

  final List<AnswerDto>? answers;

  Map<String, dynamic> toJson() => _$CreateTurnRequestToJson(this);
}
