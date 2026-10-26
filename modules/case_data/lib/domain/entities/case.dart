import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/domain/entities/case_status.dart';
import 'package:case_data/domain/entities/last_turn.dart';
import 'package:case_data/domain/entities/next_action.dart';
import 'package:case_data/domain/entities/plan_status.dart';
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
    this.activeTurnId,
    this.nextAction,
    this.lastTurn,
    this.submissionTracks = const [],
  });

  final String id;
  final String title;
  final CaseStatus status;
  final PlanStatus planStatus;
  final DateTime createdAt;
  final DateTime updatedAt;
  final Facts facts;

  /// Ход в `processing`; `null` — разбора нет.
  final String? activeTurnId;

  /// Старший повод действовать (D68): у дела без плана — откуда S3 знает
  /// о `stop`; `null` — делать нечего.
  final NextAction? nextAction;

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
    status,
    planStatus,
    createdAt,
    updatedAt,
    facts,
    activeTurnId,
    nextAction,
    lastTurn,
    submissionTracks,
  ];
}
