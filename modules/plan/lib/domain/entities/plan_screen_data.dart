import 'package:alimony_core/alimony_core.dart';
import 'package:equatable/equatable.dart';
import 'package:plan/domain/entities/submissions_entry.dart';

/// Готовый к показу план S8 — всё, что экран рисует, уже посчитано:
/// группы, статусы строк документов, даты сроков. Виджеты только
/// форматируют (AG-0015).
class PlanScreenData extends Equatable {
  const PlanScreenData({
    required this.algorithm,
    required this.caseTitle,
    required this.createdAt,
    required this.summary,
    required this.stepCount,
    required this.documentCount,
    required this.nearestDeadline,
    required this.warnings,
    required this.assumptions,
    required this.groups,
    required this.hasDocuments,
    this.submissionsEntry,
    this.archivedAt,
    this.archive,
  });

  /// `unknown` — шапка без названия алгоритма.
  final PlanAlgorithm algorithm;

  /// Название дела: «{должник} · план от {дата}».
  final String caseTitle;

  /// Дата плана в шапке — `plan.created_at`, номер версии не показываем.
  final DateTime createdAt;

  final String summary;

  /// Метрики резюме.
  final int stepCount;
  final int documentCount;

  /// Ближайшая посчитанная дата срока; `null` — «—».
  final DateTime? nearestDeadline;

  /// `warnings[].text`.
  final List<String> warnings;

  final List<String> assumptions;

  /// Группы шагов в порядке «сейчас», «потом», «если»; пустых нет.
  final List<PlanStepGroup> groups;

  /// В `plan.documents` есть документ из каталога: S8, иначе S8-wait.
  final bool hasDocuments;

  /// Строка «Мои подачи» над шагами (AG-0023); `null` — подач нет.
  final SubmissionsEntry? submissionsEntry;

  /// Дело завершено — S8 только для чтения (AG-0031, Д-111): баннер, без
  /// «Ситуация изменилась» и «Это не так»; `null` — в работе.
  final DateTime? archivedAt;

  /// Прежняя версия плана — S8 в архиве с S10 (D72, SPEC AG-0033 §3):
  /// шапка «План · версия N», баннер, «К текущему плану», документы без
  /// статусов и скачивания; `null` — план хода.
  final PlanVersionArchive? archive;

  bool get isArchived => archivedAt != null;

  bool get isArchiveVersion => archive != null;

  @override
  List<Object?> get props => [
    algorithm,
    caseTitle,
    createdAt,
    summary,
    stepCount,
    documentCount,
    nearestDeadline,
    warnings,
    assumptions,
    groups,
    hasDocuments,
    submissionsEntry,
    archivedAt,
    archive,
  ];
}

/// Группа шагов S8.
enum PlanGroupKind {
  /// «СЕЙЧАС» — `phase: now` и незнакомая группа.
  now,

  /// «ПОТОМ».
  later,

  /// «ЕСЛИ» — шаги свёрнутой строкой-условием.
  conditional,
}

class PlanStepGroup extends Equatable {
  const PlanStepGroup({required this.kind, required this.steps});

  final PlanGroupKind kind;
  final List<PlanStepItem> steps;

  @override
  List<Object?> get props => [kind, steps];
}

/// Шаг плана для показа.
class PlanStepItem extends Equatable {
  const PlanStepItem({
    required this.number,
    required this.title,
    required this.body,
    required this.documents,
    this.condition,
    this.deadline,
    this.dueDate,
    this.showsWaitBadge = false,
  });

  /// `PlanStep.n`.
  final int number;
  final String title;
  final String body;

  /// Строки документов, которые есть в каталоге, в порядке модели.
  final List<PlanDocumentItem> documents;

  /// Текст условия — только у шагов группы «ЕСЛИ».
  final String? condition;

  /// Срок шага; `null` — срока нет.
  final Deadline? deadline;

  /// Посчитанная дата срока (`DeadlineResolver`); `null` — срок относительный.
  final DateTime? dueDate;

  /// Бейдж «ОТВЕТ ДО» — шаг `wait` с посчитанной датой. Тогда строки срока
  /// под телом нет: дата названа в бейдже.
  final bool showsWaitBadge;

  @override
  List<Object?> get props => [
    number,
    title,
    body,
    documents,
    condition,
    deadline,
    dueDate,
    showsWaitBadge,
  ];
}

/// Статус строки документа (SPEC AG-0015 §3.1). `pending` — ⏳ Q23.
enum PlanDocumentStatus {
  /// Данных хватает — `check_circle` и `download`.
  ready,

  /// `plan.missing_fields[template_id]` не пуст — «НУЖНЫ ДАННЫЕ».
  missing,

  /// `has_template: false` — строка без статуса, ведёт на S9-wait (D21, D61).
  noTemplate,

  /// Подан по этому плану (D62) — пилюля «ПОДАНО» вместо `download`;
  /// в «Скачать все» — как готовый.
  submitted,

  /// Прежняя версия плана (D72): нейтральная `description`, без нажатия
  /// и скачивания — хранение редакций по версиям не решено (⏳ Q69).
  archived,
}

class PlanDocumentItem extends Equatable {
  const PlanDocumentItem({
    required this.templateId,
    required this.title,
    required this.status,
  });

  final String templateId;

  /// Название из каталога.
  final String title;

  final PlanDocumentStatus status;

  @override
  List<Object?> get props => [templateId, title, status];
}

/// S8 в архиве: какая версия и какая сейчас действует.
class PlanVersionArchive extends Equatable {
  const PlanVersionArchive({
    required this.version,
    this.currentVersion,
    this.currentTurnId,
  });

  final int version;

  /// Номер действующей версии — в баннере; `null` — баннер без него.
  final int? currentVersion;

  /// Ход действующей версии — «Открыть» и «К текущему плану»; `null` —
  /// переходов нет.
  final String? currentTurnId;

  @override
  List<Object?> get props => [version, currentVersion, currentTurnId];
}
