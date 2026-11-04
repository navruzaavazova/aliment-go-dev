import 'package:alimony_core/alimony_core.dart';
import 'package:equatable/equatable.dart';
import 'package:plan/domain/entities/plan_screen_data.dart';

/// Что показать на S8 по итогу хода.
sealed class PlanOutcome extends Equatable {
  const PlanOutcome();
}

/// Ход `ready` — план: S8 или S8-wait по [PlanScreenData.hasDocuments].
class PlanReady extends PlanOutcome {
  const PlanReady(this.data);

  final PlanScreenData data;

  @override
  List<Object?> get props => [data];
}

/// «Действий не требуется» (D74): план `no_action` без шагов — S8 с сутью
/// [PlanScreenData.summary] и «Ситуация изменилась». Это не `stop`:
/// обычная версия плана, в архиве — так же, только для чтения.
class PlanNoAction extends PlanOutcome {
  const PlanNoAction(this.data);

  final PlanScreenData data;

  @override
  List<Object?> get props => [data];
}

/// Ход `stop` — S8-stop «нужен юрист».
class PlanStopped extends PlanOutcome {
  const PlanStopped({
    required this.reason,
    required this.caseTitle,
    this.completedAt,
    this.archivedAt,
    this.enforcementStatus,
  });

  /// `unknown` — тексты `out_of_scope`.
  final StopReason reason;

  final String caseTitle;

  /// Когда ход закончился — дата в подзаголовке; `null` — без даты.
  final DateTime? completedAt;

  /// Дело завершено — без «Изменить ответ» (AG-0031); `null` — в работе.
  final DateTime? archivedAt;

  /// Статус производства дела — чипсы S5 по «Изменить ответ» (D73).
  final EnforcementStatus? enforcementStatus;

  @override
  List<Object?> get props => [
    reason,
    caseTitle,
    completedAt,
    archivedAt,
    enforcementStatus,
  ];
}

/// Ход не `ready` и не `stop` (идёт, упал, отменён, итог битый) — к делу.
class PlanNotAvailable extends PlanOutcome {
  const PlanNotAvailable();

  @override
  List<Object?> get props => [];
}
