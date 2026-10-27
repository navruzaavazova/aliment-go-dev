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
    required this.situationText,
    this.submissionsEntry,
    this.archivedAt,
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

  /// `facts.situation.text` дела — «Ситуация изменилась» и «Это не так»
  /// открывают S5 с ним (D58); `null` — поле пустое.
  final String? situationText;

  /// Строка «Мои подачи» над шагами (AG-0023); `null` — подач нет.
  final SubmissionsEntry? submissionsEntry;

  /// Дело завершено — S8 только для чтения (AG-0031, Д-111): баннер, без
  /// «Ситуация изменилась» и «Это не так»; `null` — в работе.
  final DateTime? archivedAt;

  bool get isArchived => archivedAt != null;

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
    situationText,
    submissionsEntry,
    archivedAt,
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
