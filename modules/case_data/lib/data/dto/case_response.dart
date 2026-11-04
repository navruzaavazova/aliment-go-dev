import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/data/dto/case_digest_response.dart';
import 'package:case_data/data/dto/last_turn_response.dart';
import 'package:case_data/data/dto/next_action_response.dart';
import 'package:case_data/data/dto/submission_track_response.dart';
import 'package:case_data/domain/entities/case_status.dart';
import 'package:case_data/domain/entities/plan_status.dart';
import 'package:json_annotation/json_annotation.dart';

part 'case_response.g.dart';

/// Ответ `POST /api/v1/cases`, `PATCH /api/v1/cases/{case_id}/facts`,
/// `GET` дела и записей подачи — схема `Case` контракта.
///
/// Enum'ы — доменные, своих `*Dto`-копий нет: значения те же, и лишний
/// маппинг только добавил бы место, где они разойдутся.
@JsonSerializable(createToJson: false, fieldRename: FieldRename.snake)
class CaseResponse {
  const CaseResponse({
    required this.id,
    required this.title,
    required this.status,
    required this.planStatus,
    required this.createdAt,
    required this.updatedAt,
    required this.facts,
    this.rawFacts = const {},
    this.customTitle,
    this.archivedAt,
    this.activeTurnId,
    this.nextAction,
    this.digest,
    this.lastTurn,
    this.submissionTracks = const [],
  });

  factory CaseResponse.fromJson(Map<String, dynamic> json) =>
      _$CaseResponseFromJson(json);

  final String id;
  final String title;

  /// Своё название (AG-0031); ПДн — свободный текст.
  final String? customTitle;

  /// Когда дело завершили; `null` — не завершено (AG-0031).
  final DateTime? archivedAt;

  /// `Case` контракта собран из `CaseSummary` — сводка есть и здесь: плашка
  /// диалога удаления на S3 (AG-0031). Без поля — пустая.
  final CaseDigestResponse? digest;

  @JsonKey(unknownEnumValue: CaseStatus.unknown)
  final CaseStatus status;

  @JsonKey(unknownEnumValue: PlanStatus.unknown)
  final PlanStatus planStatus;

  final DateTime createdAt;
  final DateTime updatedAt;
  final Facts facts;

  /// Тот же `facts` без разбора — [Facts] теряет ветки вне анкеты (D74).
  @JsonKey(readValue: _readRawFacts)
  final Map<String, Object?> rawFacts;

  /// Ход в `processing` (AG-0011); `null` — разбора нет.
  final String? activeTurnId;

  /// Старший повод действовать (D68); у сервера без поля — `null`.
  final NextActionResponse? nextAction;

  /// Последний законченный ход (D68); у сервера без поля — `null`.
  final LastTurnResponse? lastTurn;

  /// Сроки подач (D63); у сервера без поля — пусто.
  @JsonKey(defaultValue: <SubmissionTrackResponse>[])
  final List<SubmissionTrackResponse> submissionTracks;
}

/// `facts` ответа как есть; не объект — пусто (тогда упадёт разбор [Facts]).
Object? _readRawFacts(Map<dynamic, dynamic> json, String _) =>
    switch (json['facts']) {
      final Map<String, Object?> facts => facts,
      _ => const <String, Object?>{},
    };
