import 'package:case_data/domain/entities/turn_failure_code.dart';
import 'package:case_data/domain/entities/turn_stage.dart';
import 'package:case_data/domain/entities/turn_status.dart';
import 'package:json_annotation/json_annotation.dart';

part 'turn_response.g.dart';

/// Ответ `GET /cases/{case_id}/turns/{turn_id}` и `POST …/cancel` — схема
/// `Turn` контракта.
///
/// `index` не маппится: экранам он не нужен. Enum'ы — доменные,
/// как у `CaseResponse`.
@JsonSerializable(createToJson: false, fieldRename: FieldRename.snake)
class TurnResponse {
  const TurnResponse({
    required this.id,
    required this.caseId,
    required this.status,
    required this.input,
    required this.createdAt,
    this.completedAt,
    this.stage,
    this.failure,
    this.result,
  });

  factory TurnResponse.fromJson(Map<String, dynamic> json) =>
      _$TurnResponseFromJson(json);

  final String id;
  final String caseId;

  /// Разбор — `TurnStatus.fromWire`: у статуса значение провода в поле,
  /// а не в `@JsonValue` (он приходит и в `details.status` у 409).
  @JsonKey(fromJson: TurnStatus.fromWire)
  final TurnStatus status;

  /// Сырой `TurnRequest`: вариант разбирает маппер — `message` или то,
  /// что клиент этой версии повторить не умеет.
  final Map<String, dynamic> input;

  final DateTime createdAt;

  /// Когда ход закончился; у идущего — `null`.
  final DateTime? completedAt;

  @JsonKey(unknownEnumValue: TurnStage.unknown)
  final TurnStage? stage;

  final TurnFailureResponse? failure;

  /// Сырой `TurnResult`: вариант — `oneOf` с дискриминатором `status` —
  /// разбирает маппер, как и [input].
  final Map<String, dynamic>? result;
}

/// Вложенный объект `failure` — почему ход упал.
@JsonSerializable(createToJson: false)
class TurnFailureResponse {
  const TurnFailureResponse({required this.code});

  factory TurnFailureResponse.fromJson(Map<String, dynamic> json) =>
      _$TurnFailureResponseFromJson(json);

  @JsonKey(unknownEnumValue: TurnFailureCode.unknown)
  final TurnFailureCode code;
}
