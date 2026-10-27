import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/case_data.dart';
import 'package:equatable/equatable.dart';

/// Чем закончилась отметка подачи с S9 (AG-0022). Форма отметки — чужая
/// фича: роутер переводит её итог в этот тип. «Назад» с формы — `null`.
sealed class MarkSubmissionOutcome extends Equatable {
  const MarkSubmissionOutcome();
}

/// Подача [submission] записана: [caseEntity] — дело уже с ней.
final class SubmissionMarked extends MarkSubmissionOutcome {
  const SubmissionMarked(this.caseEntity, {required this.submission});

  final Case caseEntity;

  /// Что отправлено: по ней тост «Ответ ждём до D». Состояние S9 — по
  /// подачам дела (D62): последняя может быть другой.
  final Submission submission;

  @override
  List<Object?> get props => [caseEntity, submission];
}

/// Дела больше нет (`404`).
final class SubmissionMarkCaseGone extends MarkSubmissionOutcome {
  const SubmissionMarkCaseGone();

  @override
  List<Object?> get props => const [];
}

/// Дело завершили на другом устройстве (Д-112) — S9 перечитывается
/// и открывается только для чтения.
final class SubmissionMarkCaseArchived extends MarkSubmissionOutcome {
  const SubmissionMarkCaseArchived();

  @override
  List<Object?> get props => const [];
}
