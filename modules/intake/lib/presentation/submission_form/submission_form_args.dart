import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/case_data.dart';
import 'package:equatable/equatable.dart';
import 'package:reference/reference.dart';

/// Что открыть в форме подачи S4.5b.
///
/// Два источника (SPEC AG-0022 §1):
/// - анкета ([SubmissionFormArgs.create], [SubmissionFormArgs.edit]) — форма
///   ничего не сохраняет и не знает черновика: итог [SubmissionFormResult]
///   записывает тот, кто её открыл;
/// - план ([SubmissionFormArgs.fromPlan], S9 «Отметить») — форма сама
///   пишет подачу в дело (`addSubmission`, D62): загрузка, ошибки `422`
///   у полей и тост сети остаются на форме.
class SubmissionFormArgs extends Equatable {
  /// Новая подача документа [item], выбранного из каталога.
  SubmissionFormArgs.create(CatalogItem this.item)
    : templateId = item.id,
      submission = null,
      plan = null;

  /// Правка сохранённой подачи. [item] — `null`, если документа подачи
  /// нет в текущей версии каталога: подача не теряется.
  SubmissionFormArgs.edit({
    required Submission this.submission,
    required this.item,
  }) : templateId = submission.templateId,
       plan = null;

  /// Отметка подачи документа плана [item] с S9: документ не меняется,
  /// ответа нет, дата — сегодня.
  SubmissionFormArgs.fromPlan({
    required CatalogItem this.item,
    required SubmissionPlanContext this.plan,
  }) : templateId = item.id,
       submission = null;

  final String templateId;
  final CatalogItem? item;

  /// Подача, которую правят; `null` — новая.
  final Submission? submission;

  /// Откуда открыта отметка из плана; `null` — из анкеты.
  final SubmissionPlanContext? plan;

  bool get isEditing => submission != null;

  bool get isFromPlan => plan != null;

  @override
  List<Object?> get props => [templateId, item, submission, plan];
}

/// Документ плана, подачу которого отмечают: дело, шаг — для шапки
/// «Шаг N · {название}» и подписи «Из плана · шаг N», срок шага — для
/// подписи «Ответ ждём до D». Шага нет — документа нет ни в одном шаге.
/// [planCreatedAt] — когда построен план: дата подачи не раньше его дня,
/// иначе S9 и S8 подачу не увидят (D62); `null` — без этой проверки.
class SubmissionPlanContext extends Equatable {
  const SubmissionPlanContext({
    required this.caseId,
    this.stepNumber,
    this.stepTitle,
    this.deadline,
    this.planCreatedAt,
  });

  final String caseId;
  final int? stepNumber;
  final String? stepTitle;
  final Deadline? deadline;
  final DateTime? planCreatedAt;

  @override
  List<Object?> get props => [
    caseId,
    stepNumber,
    stepTitle,
    deadline,
    planCreatedAt,
  ];
}

/// Чем закончилась форма. «Назад» — без результата: ничего не сохранено.
sealed class SubmissionFormResult extends Equatable {
  const SubmissionFormResult();
}

/// Из анкеты: «Сохранить подачу» — подача проверена и готова к записи.
final class SubmissionSaved extends SubmissionFormResult {
  const SubmissionSaved(this.submission);

  final Submission submission;

  @override
  List<Object?> get props => [submission];
}

/// Из анкеты: «Удалить подачу» подтверждено.
final class SubmissionDeleted extends SubmissionFormResult {
  const SubmissionDeleted();

  @override
  List<Object?> get props => const [];
}

/// Из плана: подача [submission] записана в дело — [caseEntity] уже с ней.
final class SubmissionAdded extends SubmissionFormResult {
  const SubmissionAdded(this.caseEntity, {required this.submission});

  final Case caseEntity;

  /// Что отправлено — по ней тост «Ответ ждём до D».
  final Submission submission;

  @override
  List<Object?> get props => [caseEntity, submission];
}

/// Из плана: дела больше нет (`404`) — отмечать некуда.
final class SubmissionCaseGone extends SubmissionFormResult {
  const SubmissionCaseGone();

  @override
  List<Object?> get props => const [];
}
