import 'package:json_annotation/json_annotation.dart';

part 'turn_accepted_response.g.dart';

/// Ответ `202` на запуск хода — схема `TurnAccepted`. `status` всегда
/// `processing`, клиенту он не нужен: дальше — поллинг хода (AG-0013).
@JsonSerializable(createToJson: false, fieldRename: FieldRename.snake)
class TurnAcceptedResponse {
  const TurnAcceptedResponse({required this.turnId});

  factory TurnAcceptedResponse.fromJson(Map<String, dynamic> json) =>
      _$TurnAcceptedResponseFromJson(json);

  final String turnId;
}
