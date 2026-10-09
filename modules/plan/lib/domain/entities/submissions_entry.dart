import 'package:case_data/case_data.dart';
import 'package:equatable/equatable.dart';

/// Строка «Мои подачи» на S8 (SPEC AG-0023 §1) — сводка треков бэкенда
/// (D63): сколько вышло, сколько ждут и ближайший срок. Клиент сроки
/// не считает.
class SubmissionsEntry extends Equatable {
  const SubmissionsEntry({
    required this.overdueCount,
    required this.waitingCount,
    this.nearest,
  });

  /// Строка есть, когда у дела есть хотя бы одна подача; иначе `null`.
  static SubmissionsEntry? of(Case caseEntity) {
    if (caseEntity.facts.submissions.isEmpty) return null;

    final summary = SubmissionTracksSummary.of(caseEntity);

    return SubmissionsEntry(
      overdueCount: summary.count(SubmissionTrackState.overdue),
      waitingCount:
          summary.count(SubmissionTrackState.waiting) +
          summary.count(SubmissionTrackState.check) +
          summary.count(SubmissionTrackState.inTransit),
      nearest: summary.nearest,
    );
  }

  /// Срок ответа вышел — строка в ошибке, подпись «Срок ответа вышел · N».
  final int overdueCount;

  /// Ждут ответа: срок идёт или письмо в пути.
  final int waitingCount;

  /// Ближайший идущий срок — ответа или жалобы; `null` — нет.
  final SubmissionDue? nearest;

  bool get isOverdue => overdueCount > 0;

  @override
  List<Object?> get props => [overdueCount, waitingCount, nearest];
}
