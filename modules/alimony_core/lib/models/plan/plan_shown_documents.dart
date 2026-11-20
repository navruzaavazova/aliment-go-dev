import 'package:alimony_core/models/plan/plan.dart';
import 'package:alimony_core/models/plan/plan_document.dart';
import 'package:alimony_core/models/plan/plan_step.dart';

/// Документы плана, которые экран показывает (D83, ревью AG-0047).
///
/// Один источник правды для счётчиков документов S8 и S3: документы шага
/// на прошедший срок (`PlanStep.overdue_documents`) входят в
/// `Plan.documents`, но показываются только когда срок шага прошёл.
extension PlanShownDocuments on Plan {
  /// `Plan.documents` без `overdue_documents` шагов, у которых они
  /// не показаны ([isOverdueShown] вернул `false` или не задан — экрану
  /// без даты срока). Документ, который стоит и в документах шага, и в
  /// «или», и в показанных `overdue_documents` другого шага, остаётся.
  List<PlanDocument> shownDocuments({
    bool Function(PlanStep step)? isOverdueShown,
  }) {
    final shown = <String>{
      for (final step in steps) ...[
        ...step.documents,
        for (final alternative in step.alternatives) ...alternative.documents,
        if (isOverdueShown?.call(step) ?? false) ...step.overdueDocuments,
      ],
    };
    final hidden = {
      for (final step in steps) ...step.overdueDocuments,
    }.difference(shown);

    return [
      for (final document in documents)
        if (!hidden.contains(document.templateId)) document,
    ];
  }
}
