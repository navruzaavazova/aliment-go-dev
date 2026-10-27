import 'package:case_data/case_data.dart';
import 'package:equatable/equatable.dart';

/// Чем закончилась форма подачи S4.5b, открытая с «Мои подачи» — свой
/// тип: типов `intake` в модуле нет (фича от фичи не зависит, D46).
/// Перевод из итога формы — в модуле навигации.
sealed class SubmissionsFormOutcome extends Equatable {
  const SubmissionsFormOutcome();
}

/// Подача добавлена или изменена — [caseEntity] уже с ней.
final class SubmissionsCaseChanged extends SubmissionsFormOutcome {
  const SubmissionsCaseChanged(this.caseEntity);

  final Case caseEntity;

  @override
  List<Object?> get props => [caseEntity];
}

/// Подача удалена — [caseEntity] уже без неё.
final class SubmissionsSubmissionRemoved extends SubmissionsFormOutcome {
  const SubmissionsSubmissionRemoved(this.caseEntity);

  final Case caseEntity;

  @override
  List<Object?> get props => [caseEntity];
}

/// `404` на правке или удалении — подачи нет: тост и перечитать.
final class SubmissionsSubmissionGone extends SubmissionsFormOutcome {
  const SubmissionsSubmissionGone();

  @override
  List<Object?> get props => const [];
}

/// `404` на новой подаче — дела нет.
final class SubmissionsCaseGone extends SubmissionsFormOutcome {
  const SubmissionsCaseGone();

  @override
  List<Object?> get props => const [];
}

/// Куда встать в форме правки (SPEC AG-0023 §5).
enum SubmissionEditFocus { none, response, deliveredAt }

/// Дело завершили на другом устройстве (Д-112) — перечитать: экран
/// откроется только для чтения.
final class SubmissionsCaseArchived extends SubmissionsFormOutcome {
  const SubmissionsCaseArchived();

  @override
  List<Object?> get props => const [];
}
