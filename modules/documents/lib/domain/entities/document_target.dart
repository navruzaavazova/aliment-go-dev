import 'package:alimony_core/alimony_core.dart';
import 'package:equatable/equatable.dart';

/// Какой документ открыт на S9: документ плана [templateId] по делу
/// [caseId]. Шаг — для подзаголовка «Шаг N · {название}»; `null` — документ
/// не стоит ни в одном шаге плана.
///
/// [deadline] — срок шага: число дней в плашке «Отметить» и срок ответа
/// после отметки (AG-0022). [planCreatedAt] — когда построен план: подача
/// не раньше этого дня — подача по плану, документ ПОДАН (D62); `null` —
/// ПОДАНО не показывается.
///
/// [entry] — откуда открыт (AG-0023): из плана; из «Мои подачи» с шагом
/// плана; из «Мои подачи» шаблоном каталога — выход «не в плане»: шапка —
/// название дела, плашки «Отметить» нет. [turnId] — ход плана: S9-submitted
/// открывает с ним «Мои подачи».
class DocumentTarget extends Equatable {
  const DocumentTarget({
    required this.caseId,
    required this.templateId,
    this.stepNumber,
    this.stepTitle,
    this.deadline,
    this.planCreatedAt,
    this.turnId,
    this.entry = DocumentEntry.plan,
  });

  /// S9 шаблона из каталога — выход «не в плане» из «Мои подачи».
  const DocumentTarget.fromCatalog({
    required this.caseId,
    required this.templateId,
    this.turnId,
  }) : stepNumber = null,
       stepTitle = null,
       deadline = null,
       planCreatedAt = null,
       entry = DocumentEntry.catalog;

  final String caseId;
  final String templateId;
  final int? stepNumber;
  final String? stepTitle;
  final Deadline? deadline;
  final DateTime? planCreatedAt;
  final String? turnId;
  final DocumentEntry entry;

  /// Вариант «из каталога»: без шага, дня плана и «Отметить».
  bool get isFromCatalog => entry == DocumentEntry.catalog;

  /// Открыт из «Мои подачи» — плашки «Мои подачи» на S9 нет: экран уже под ним.
  bool get isFromSubmissions => entry != DocumentEntry.plan;

  @override
  List<Object?> get props => [
    caseId,
    templateId,
    stepNumber,
    stepTitle,
    deadline,
    planCreatedAt,
    turnId,
    entry,
  ];
}

/// Откуда открыт S9.
enum DocumentEntry {
  /// Строка документа на S8.
  plan,

  /// Выход «в плане» из «Мои подачи».
  submissions,

  /// Выход «не в плане» из «Мои подачи» — шаблон каталога.
  catalog,
}
