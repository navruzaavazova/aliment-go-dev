import 'package:case_data/case_data.dart';
import 'package:equatable/equatable.dart';

/// Чем закончилась отметка подачи с S9 (AG-0022). Форма отметки — чужая
/// фича: роутер переводит её итог в этот тип. «Назад» с формы — `null`.
sealed class MarkSubmissionOutcome extends Equatable {
  const MarkSubmissionOutcome();
}

/// Подача записана: [caseEntity] — дело уже с ней.
final class SubmissionMarked extends MarkSubmissionOutcome {
  const SubmissionMarked(this.caseEntity);

  final Case caseEntity;

  @override
  List<Object?> get props => [caseEntity];
}

/// Дела больше нет (`404`).
final class SubmissionMarkCaseGone extends MarkSubmissionOutcome {
  const SubmissionMarkCaseGone();

  @override
  List<Object?> get props => const [];
}
