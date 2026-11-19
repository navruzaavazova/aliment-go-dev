import 'package:alimony_core/alimony_core.dart';
import 'package:plan/domain/entities/plan_block_section.dart';
import 'package:plan/domain/entities/plan_screen_data.dart';

/// Готовые данные S8 для скачивания (AG-0017): шаги со строками документов;
/// шаги-ветки (D73) — с условием.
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

  /// Шаги с документами; [branch] — шаги с условием, в «Скачать все»
  /// не входят.
  static List<PlanStepItem> steps(
    List<List<PlanDocumentItem>> steps, {
    bool branch = false,
  }) => [
    for (final (i, documents) in steps.indexed)
      PlanStepItem(
        number: i + 1,
        title: 'Шаг',
        body: 'Что делать',
        documents: documents,
        condition: branch ? 'Пришла отписка' : null,
      ),
  ];

  /// План из частей шагов подряд; [sections] — шаги разделов блоков.
  static PlanScreenData data(
    List<List<PlanStepItem>> parts, {
    List<PlanBlockSection> sections = const [],
  }) => PlanScreenData(
    algorithm: PlanAlgorithm.base,
    caseTitle: 'Иванов И. И.',
    createdAt: DateTime.utc(2026, 9, 19, 10),
    summary: 'Резюме',
    stepCount: 1,
    documentCount: 1,
    nearestDeadline: null,
    warnings: const [],
    assumptions: const [],
    mainSteps: [for (final part in parts) ...part],
    sections: sections,
    hasDocuments: true,
  );
}
