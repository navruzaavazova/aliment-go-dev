import 'package:case_data/domain/entities/submission_track.dart';
import 'package:equatable/equatable.dart';

/// Ближайший срок ответа среди подач `waiting` и `check` —
/// `CaseDigest.nearest_reply` контракта (D69): «ответ до D» и прогресс
/// «N из M» у полной карточки дела.
class NearestReply extends Equatable {
  const NearestReply({
    required this.submissionId,
    required this.dueAt,
    required this.deadlineKind,
    required this.deadlineTotal,
    required this.elapsed,
  });

  final String submissionId;

  /// Местная дата без времени.
  final DateTime dueAt;

  /// `workingDays` или `calendarDays`; незнакомое — `unknown`, прогресса нет.
  final TrackDeadlineKind deadlineKind;
  final int deadlineTotal;
  final int elapsed;

  @override
  List<Object?> get props => [
    submissionId,
    dueAt,
    deadlineKind,
    deadlineTotal,
    elapsed,
  ];
}
