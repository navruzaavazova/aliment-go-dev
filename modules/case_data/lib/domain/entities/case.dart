import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/domain/entities/case_digest.dart';
import 'package:case_data/domain/entities/case_status.dart';
import 'package:case_data/domain/entities/case_summary.dart';
import 'package:case_data/domain/entities/last_turn.dart';
import 'package:case_data/domain/entities/next_action.dart';
import 'package:case_data/domain/entities/plan_status.dart';
import 'package:case_data/domain/entities/raw_facts.dart';
import 'package:case_data/domain/entities/submission_track.dart';
import 'package:equatable/equatable.dart';

/// Дело взыскателя: состояние [facts] плюс то, что о деле знает сервер.
///
/// `title` собирает бэкенд (architecture §7.1), клиент его только показывает.
class Case extends Equatable {
  const Case({
    required this.id,
    required this.title,
    required this.status,
    required this.planStatus,
    required this.createdAt,
    required this.updatedAt,
    required this.facts,
    this.rawFacts = RawFacts.empty,
    this.customTitle,
    this.archivedAt,
    this.activeTurnId,
    this.nextAction,
    this.digest = CaseDigest.empty,
    this.lastTurn,
    this.submissionTracks = const [],
  });

  final String id;
  final String title;

  /// Своё название (AG-0031); ПДн. Показ — [displayTitle].
  final String? customTitle;

  final CaseStatus status;

  /// Когда дело завершили; `null` — не завершено (AG-0031).
  final DateTime? archivedAt;

  final PlanStatus planStatus;
  final DateTime createdAt;
  final DateTime updatedAt;
  final Facts facts;

  /// Те же факты сырым JSON: по пути `Question.field` S7 блока видит,
  /// отвечен ли вопрос (D74). ПДн.
  final RawFacts rawFacts;

  /// Ход в `processing`; `null` — разбора нет.
  final String? activeTurnId;

  /// Старший повод действовать (D68): у дела без плана — откуда S3 знает
  /// о `stop`; `null` — делать нечего.
  final NextAction? nextAction;

  /// Сводка, как у карточки на S2 (D69): плашка диалога удаления на S3.
  final CaseDigest digest;

  /// Название на экране: своё, если есть, иначе из плана (AG-0031).
  String get displayTitle => customTitle ?? title;

  /// Завершено — только чтение (AG-0031).
  bool get isArchived => status.isArchived;

  /// То же дело карточкой списка — шит действий и плашка удаления на S3
  /// строятся так же, как на S2 (AG-0031).
  CaseSummary get summary => CaseSummary(
    id: id,
    title: title,
    customTitle: customTitle,
    status: status,
    archivedAt: archivedAt,
    planStatus: planStatus,
    activeTurnId: activeTurnId,
    nextAction: nextAction,
    digest: digest,
    createdAt: createdAt,
    updatedAt: updatedAt,
  );

  /// Последний законченный ход (D68): по нему S3 видит `stop`, даже когда
  /// `next_action` занят жалобой. `null` — ходов не было.
  final LastTurn? lastTurn;

  /// Сроки и состояния подач `facts.submissions` — считает сервер (D63).
  final List<SubmissionTrack> submissionTracks;

  /// Трек подачи с id [submissionId]; `null` — у подачи нет `id` или трека.
  SubmissionTrack? trackOf(String? submissionId) {
    if (submissionId == null) return null;

    for (final track in submissionTracks) {
      if (track.submissionId == submissionId) return track;
    }

    return null;
  }

  @override
  List<Object?> get props => [
    id,
    title,
    customTitle,
    status,
    archivedAt,
    planStatus,
    createdAt,
    updatedAt,
    facts,
    rawFacts,
    activeTurnId,
    nextAction,
    digest,
    lastTurn,
    submissionTracks,
  ];
}
