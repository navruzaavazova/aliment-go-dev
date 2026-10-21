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
  }) => _of(
    activeTurnId: summary.activeTurnId,
    action: summary.nextAction,
    status: summary.status,
    planStatus: summary.planStatus,
    hasUnfinishedDraft: hasUnfinishedDraft,
  );

  /// Та же пилюля для дела целиком — статус в сводке S3.
  static CasePillKind? ofCase(Case value, {required bool hasUnfinishedDraft}) =>
      _of(
        activeTurnId: value.activeTurnId,
        action: value.nextAction,
        status: value.status,
        planStatus: value.planStatus,
        hasUnfinishedDraft: hasUnfinishedDraft,
      );

  static CasePillKind? _of({
    required String? activeTurnId,
    required NextAction? action,
    required CaseStatus status,
    required PlanStatus planStatus,
    required bool hasUnfinishedDraft,
  }) {
    if (activeTurnId != null) return CasePillKind.processing;

    final byAction = switch (action?.kind) {
      NextActionKind.responseOverdue => CasePillKind.responseOverdue,
      NextActionKind.appealRunning => CasePillKind.appealRunning,
      NextActionKind.stop => CasePillKind.stop,
      NextActionKind.missingData => CasePillKind.missingData,
      NextActionKind.readyToSubmit => CasePillKind.readyToSubmit,
      NextActionKind.planStale => CasePillKind.planStale,
      NextActionKind.unknown || null => null,
    };
    if (byAction != null) return byAction;

    if (hasUnfinishedDraft || status == CaseStatus.draft) {
      return CasePillKind.draft;
    }

    return planStatus == PlanStatus.stale ? CasePillKind.planStale : null;
  }
}
