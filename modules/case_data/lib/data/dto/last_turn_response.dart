import 'package:case_data/domain/entities/turn_status.dart';
import 'package:json_annotation/json_annotation.dart';

part 'last_turn_response.g.dart';

/// `Case.last_turn` — схема `LastTurn` контракта.
@JsonSerializable(createToJson: false, fieldRename: FieldRename.snake)
class LastTurnResponse {
  const LastTurnResponse({required this.turnId, required this.status});

  factory LastTurnResponse.fromJson(Map<String, dynamic> json) =>
      _$LastTurnResponseFromJson(json);

  final String turnId;

  /// Как у `TurnResponse`: значение провода в поле enum, а не в `@JsonValue`.
  @JsonKey(fromJson: TurnStatus.fromWire)
  final TurnStatus status;
}
