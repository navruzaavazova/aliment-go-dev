import 'package:json_annotation/json_annotation.dart';

part 'create_turn_request.g.dart';

/// Тело `POST /cases/{case_id}/turns` с ситуацией — вариант `message`
/// схемы `TurnRequest`. Вариант `answers` — AG-0014.
///
/// [message] — `x-pii`: в логи не пишется (D49, ⏳ Q22).
@JsonSerializable(createFactory: false)
class CreateTurnRequest {
  const CreateTurnRequest({required this.message});

  final String message;

  Map<String, dynamic> toJson() => _$CreateTurnRequestToJson(this);
}
