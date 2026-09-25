import 'package:case_data/data/dto/answer_dto.dart';
import 'package:json_annotation/json_annotation.dart';

part 'create_turn_request.g.dart';

/// Тело `POST /cases/{case_id}/turns` — схема `TurnRequest`, `oneOf`:
/// ровно одно из [message] и [answers], второго поля в JSON нет.
@JsonSerializable(
  createFactory: false,
  includeIfNull: false,
  explicitToJson: true,
)
class CreateTurnRequest {
  /// Ход с S5.
  const CreateTurnRequest.message(String this.message) : answers = null;

  /// Ход с S7.
  const CreateTurnRequest.answers(List<AnswerDto> this.answers)
    : message = null;

  /// `x-pii`: в логи не пишется (D49, ⏳ Q22).
  final String? message;

  final List<AnswerDto>? answers;

  Map<String, dynamic> toJson() => _$CreateTurnRequestToJson(this);
}
