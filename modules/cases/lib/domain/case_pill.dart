import 'package:case_data/case_data.dart';
import 'package:cases/domain/entities/case_pill_kind.dart';

/// Пилюля карточки дела — минимум до AG-0030 (D68).
///
/// Идёт разбор важнее всего: о нём человек спрашивает первым. Дальше —
/// серверный повод, потом «Черновик» (дело без плана или анкета на
/// устройстве не закончена), потом «План устарел». Ничего — пилюли нет:
/// «Ждём ответ» и подписи — AG-0030.
abstract final class CasePill {
  static CasePillKind? of(
    CaseSummary summary, {
    required bool hasUnfinishedDraft,
  }) {
    if (summary.activeTurnId != null) return CasePillKind.processing;

    final byAction = switch (summary.nextAction?.kind) {
      NextActionKind.responseOverdue => CasePillKind.responseOverdue,
      NextActionKind.appealRunning => CasePillKind.appealRunning,
      NextActionKind.stop => CasePillKind.stop,
      NextActionKind.missingData => CasePillKind.missingData,
      NextActionKind.readyToSubmit => CasePillKind.readyToSubmit,
      NextActionKind.planStale => CasePillKind.planStale,
      NextActionKind.unknown || null => null,
    };
    if (byAction != null) return byAction;

    if (hasUnfinishedDraft || summary.status == CaseStatus.draft) {
      return CasePillKind.draft;
    }

    return summary.planStatus == PlanStatus.stale
        ? CasePillKind.planStale
        : null;
  }
}
