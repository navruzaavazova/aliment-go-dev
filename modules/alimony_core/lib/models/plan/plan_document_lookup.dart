import 'package:alimony_core/models/plan/plan.dart';
import 'package:alimony_core/models/plan/plan_step.dart';

/// Где документ стоит в плане — по `template_id` (AG-0046).
///
/// Один источник правды для выходов на S9 «в плане»: «Мои подачи» (D63)
/// и S10 «Подготовлен документ «…»» (D80). Документ плана без шага — шаг
/// без номера; нет ни в шагах, ни в документах — S9 «из каталога».
extension PlanDocumentLookup on Plan {
  /// Первый шаг, в документах которого есть [templateId]; нет — `null`.
  PlanStep? stepWithDocument(String templateId) {
    for (final step in steps) {
      if (step.documents.contains(templateId)) return step;
    }

    return null;
  }

  /// [templateId] — среди документов плана (`Plan.documents`).
  bool hasDocument(String templateId) =>
      documents.any((document) => document.templateId == templateId);
}
