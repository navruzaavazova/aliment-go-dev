import 'package:alimony_core/alimony_core.dart';
import 'package:plan/domain/entities/plan_screen_data.dart';

/// Готовые данные S8 для скачивания (AG-0017): группы со строками документов.
abstract final class DownloadFixture {
  static PlanDocumentItem doc(
    String templateId, {
    PlanDocumentStatus status = PlanDocumentStatus.ready,
    String? title,
  }) => PlanDocumentItem(
    templateId: templateId,
    title: title ?? 'Документ $templateId',
    status: status,
  );

  static PlanStepGroup group(
    PlanGroupKind kind,
    List<List<PlanDocumentItem>> steps,
  ) => PlanStepGroup(
    kind: kind,
    steps: [
      for (final (i, documents) in steps.indexed)
        PlanStepItem(
          number: i + 1,
          title: 'Шаг',
          body: 'Что делать',
          documents: documents,
        ),
    ],
  );

  static PlanScreenData data(List<PlanStepGroup> groups) => PlanScreenData(
    algorithm: PlanAlgorithm.base,
    caseTitle: 'Иванов И. И.',
    createdAt: DateTime.utc(2026, 9, 19, 10),
    summary: 'Резюме',
    stepCount: 1,
    documentCount: 1,
    nearestDeadline: null,
    warnings: const [],
    assumptions: const [],
    groups: groups,
    hasDocuments: true,
    situationText: null,
  );
}
