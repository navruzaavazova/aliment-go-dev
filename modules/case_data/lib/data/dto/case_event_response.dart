import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/data/dto/turn_response.dart';
import 'package:case_data/domain/entities/turn_status.dart';
import 'package:json_annotation/json_annotation.dart';

part 'case_event_response.g.dart';

/// Событие журнала дела — схема `CaseEvent` контракта (D72). Блок по `kind`
/// один, остальные — `null`; [kind] — строка: незнакомый вид маппер
/// пропускает.
@JsonSerializable(createToJson: false, fieldRename: FieldRename.snake)
class CaseEventResponse {
  const CaseEventResponse({
    required this.id,
    required this.kind,
    required this.at,
    this.turn,
    this.planVersion,
    this.submission,
    this.response,
    this.documentPrepared,
  });

  factory CaseEventResponse.fromJson(Map<String, dynamic> json) =>
      _$CaseEventResponseFromJson(json);

  final String id;
  final String kind;
  final DateTime at;
  final TurnDigestResponse? turn;
  final PlanVersionEventResponse? planVersion;
  final SubmissionEventResponse? submission;
  final ResponseEventResponse? response;
  final DocumentPreparedEventResponse? documentPrepared;
}

/// Разбор — схема `TurnDigest` контракта; в событии `turn` — с уточнениями.
@JsonSerializable(createToJson: false, fieldRename: FieldRename.snake)
class TurnDigestResponse {
  const TurnDigestResponse({
    required this.turnId,
    required this.caseId,
    required this.index,
    required this.status,
    required this.first,
    required this.clarificationsCount,
    required this.resumable,
    required this.createdAt,
    this.failure,
    this.gist,
    this.planVersion,
    this.clarifications = const [],
  });

  factory TurnDigestResponse.fromJson(Map<String, dynamic> json) =>
      _$TurnDigestResponseFromJson(json);

  final String turnId;
  final String caseId;
  final int index;

  /// Как у `TurnResponse`: значение провода в поле enum.
  @JsonKey(fromJson: TurnStatus.fromWire)
  final TurnStatus status;

  final TurnFailureResponse? failure;

  /// Свободный текст модели (D72): в логи не пишется.
  final String? gist;

  final bool first;
  final int clarificationsCount;
  final int? planVersion;
  final bool resumable;
  final DateTime createdAt;
  final List<ClarificationResponse> clarifications;
}

/// Уточнение — схема `Clarification` контракта. [answer] — сырой
/// `AnswerValue`: форму разбирает маппер, как ввод хода.
@JsonSerializable(createToJson: false, fieldRename: FieldRename.snake)
class ClarificationResponse {
  const ClarificationResponse({
    required this.questionId,
    this.answer,
    this.assumed = false,
  });

  factory ClarificationResponse.fromJson(Map<String, dynamic> json) =>
      _$ClarificationResponseFromJson(json);

  final String questionId;
  final Object? answer;
  final bool assumed;
}

/// Блок `plan_version` события.
@JsonSerializable(createToJson: false, fieldRename: FieldRename.snake)
class PlanVersionEventResponse {
  const PlanVersionEventResponse({
    required this.version,
    required this.turnId,
    required this.stepsCount,
    required this.documentsCount,
    required this.isCurrent,
  });

  factory PlanVersionEventResponse.fromJson(Map<String, dynamic> json) =>
      _$PlanVersionEventResponseFromJson(json);

  final int version;
  final String turnId;
  final int stepsCount;
  final int documentsCount;
  final bool isCurrent;
}

/// Блок `submission` события.
@JsonSerializable(createToJson: false, fieldRename: FieldRename.snake)
class SubmissionEventResponse {
  const SubmissionEventResponse({required this.count, required this.channel});

  factory SubmissionEventResponse.fromJson(Map<String, dynamic> json) =>
      _$SubmissionEventResponseFromJson(json);

  final int count;

  @JsonKey(unknownEnumValue: SubmissionChannel.unknown)
  final SubmissionChannel channel;
}

/// Блок `response` события.
@JsonSerializable(createToJson: false, fieldRename: FieldRename.snake)
class ResponseEventResponse {
  const ResponseEventResponse({
    required this.submissionId,
    required this.templateId,
    required this.response,
    this.appealDueAt,
  });

  factory ResponseEventResponse.fromJson(Map<String, dynamic> json) =>
      _$ResponseEventResponseFromJson(json);

  final String submissionId;
  final String templateId;

  @JsonKey(unknownEnumValue: SubmissionResponse.unknown)
  final SubmissionResponse response;

  final DateTime? appealDueAt;
}

/// Блок `document_prepared` события (AG-0046): документы, отданные
/// пользователю, — один или набор «Скачать все».
@JsonSerializable(createToJson: false, fieldRename: FieldRename.snake)
class DocumentPreparedEventResponse {
  const DocumentPreparedEventResponse({required this.templateIds});

  factory DocumentPreparedEventResponse.fromJson(Map<String, dynamic> json) =>
      _$DocumentPreparedEventResponseFromJson(json);

  final List<String> templateIds;
}
