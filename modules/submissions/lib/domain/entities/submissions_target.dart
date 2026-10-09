import 'package:equatable/equatable.dart';

/// Чьи подачи открыть: дело [caseId] с названием [caseTitle] — подзаголовок
/// шапки, пока дело грузится (шапка `back` без подзаголовка не бывает).
/// [turnId] — ход последнего плана:
/// по нему выход «в плане» открывает S9 со шагом (AG-0023); `null` —
/// выходы открываются как «из каталога».
class SubmissionsTarget extends Equatable {
  const SubmissionsTarget({
    required this.caseId,
    required this.caseTitle,
    this.turnId,
  });

  final String caseId;
  final String caseTitle;
  final String? turnId;

  @override
  List<Object?> get props => [caseId, caseTitle, turnId];
}
