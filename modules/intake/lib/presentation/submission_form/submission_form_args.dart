import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/case_data.dart';
import 'package:equatable/equatable.dart';
import 'package:reference/reference.dart';

/// Что открыть в форме подачи S4.5b — источник [source] и то, что из него
/// следует.
///
/// Источники (SPEC AG-0022 §1, AG-0023):
/// - анкета ([SubmissionFormArgs.create], [SubmissionFormArgs.edit]) — форма
///   ничего не сохраняет и не знает черновика: итог [SubmissionFormResult]
///   записывает тот, кто её открыл;
/// - план ([SubmissionFormArgs.fromPlan], S9 «Отметить») и «Мои подачи»
///   ([SubmissionFormArgs.fromCase], [SubmissionFormArgs.editInCase]) —
///   форма сама пишет в дело (`addSubmission`, `updateSubmission`,
///   `deleteSubmission`; D62, D63): загрузка, ошибки `422` у полей и тост
///   сети остаются на форме.
class SubmissionFormArgs extends Equatable {
  /// Из анкеты: новая подача документа [item], выбранного из каталога.
  SubmissionFormArgs.create(CatalogItem item)
    : source = IntakeCreateSource(item);

  /// Из анкеты: правка подачи. [item] — `null`, если документа подачи нет
  /// в текущей версии каталога: подача не теряется.
  SubmissionFormArgs.edit({
    required Submission submission,
    required CatalogItem? item,
  }) : source = IntakeEditSource(submission: submission, item: item);

  /// Отметка подачи документа плана [item] с S9: документ не меняется,
  /// ответа нет, дата — сегодня.
  SubmissionFormArgs.fromPlan({
    required CatalogItem item,
    required SubmissionPlanContext plan,
  }) : source = PlanMarkSource(item: item, plan: plan);

  /// «Отметить подачу» в «Мои подачи»: документ [item] выбран в S4.5a.
  SubmissionFormArgs.fromCase({
    required CatalogItem item,
    required String caseId,
  }) : source = CaseCreateSource(item: item, caseId: caseId);

  /// Правка подачи дела из «Мои подачи» (S4.5b-edit). У [submission] есть
  /// `id`; [track] — её срок с бэкенда, для подписи срока до правки полей.
  SubmissionFormArgs.editInCase({
    required String caseId,
    required Submission submission,
    required CatalogItem? item,
    SubmissionTrack? track,
    SubmissionFormFocus focus = SubmissionFormFocus.none,
  }) : source = CaseEditSource(
         caseId: caseId,
         submission: submission,
         item: item,
         track: track,
         focus: focus,
       );

  final SubmissionFormSource source;

  String get templateId => switch (source) {
    IntakeCreateSource(:final item) ||
    PlanMarkSource(:final item) ||
    CaseCreateSource(:final item) => item.id,
    IntakeEditSource(:final submission) ||
    CaseEditSource(:final submission) => submission.templateId,
  };

  /// Документ каталога; `null` — подачи нет в текущей версии каталога.
  CatalogItem? get item => switch (source) {
    IntakeCreateSource(:final item) ||
    PlanMarkSource(:final item) ||
    CaseCreateSource(:final item) => item,
    IntakeEditSource(:final item) || CaseEditSource(:final item) => item,
  };

  /// Подача, которую правят; `null` — новая.
  Submission? get submission => switch (source) {
    IntakeEditSource(:final submission) ||
    CaseEditSource(:final submission) => submission,
    _ => null,
  };

  /// Откуда открыта отметка из плана; `null` — не из плана.
  SubmissionPlanContext? get plan => switch (source) {
    PlanMarkSource(:final plan) => plan,
    _ => null,
  };

  /// Дело, в которое пишет форма; `null` — анкета, форма не пишет.
  String? get caseId => switch (source) {
    PlanMarkSource(:final plan) => plan.caseId,
    CaseCreateSource(:final caseId) || CaseEditSource(:final caseId) => caseId,
    IntakeCreateSource() || IntakeEditSource() => null,
  };

  bool get isEditing => submission != null;

  bool get isFromPlan => source is PlanMarkSource;

  @override
  List<Object?> get props => [source];
}

/// Откуда открыта форма подачи.
sealed class SubmissionFormSource extends Equatable {
  const SubmissionFormSource();
}

/// Анкета, новая подача.
final class IntakeCreateSource extends SubmissionFormSource {
  const IntakeCreateSource(this.item);

  final CatalogItem item;

  @override
  List<Object?> get props => [item];
}

/// Анкета, правка подачи из черновика.
final class IntakeEditSource extends SubmissionFormSource {
  const IntakeEditSource({required this.submission, required this.item});

  final Submission submission;
  final CatalogItem? item;

  @override
  List<Object?> get props => [submission, item];
}

/// S9 «Отметить» — подача документа плана.
final class PlanMarkSource extends SubmissionFormSource {
  const PlanMarkSource({required this.item, required this.plan});

  final CatalogItem item;
  final SubmissionPlanContext plan;

  @override
  List<Object?> get props => [item, plan];
}

/// «Мои подачи» — «Отметить подачу».
final class CaseCreateSource extends SubmissionFormSource {
  const CaseCreateSource({required this.item, required this.caseId});

  final CatalogItem item;
  final String caseId;

  @override
  List<Object?> get props => [item, caseId];
}

/// «Мои подачи» — правка подачи дела (S4.5b-edit).
final class CaseEditSource extends SubmissionFormSource {
  const CaseEditSource({
    required this.caseId,
    required this.submission,
    required this.item,
    required this.focus,
    this.track,
  });

  final String caseId;
  final Submission submission;
  final CatalogItem? item;

  /// Срок подачи с бэкенда; `null` — трека нет.
  final SubmissionTrack? track;

  /// Куда встать при открытии.
  final SubmissionFormFocus focus;

  @override
  List<Object?> get props => [caseId, submission, item, track, focus];
}

/// Куда встать в S4.5b-edit при открытии (AG-0023 SPEC §5): «Ответ
/// пришёл — отметить» — к блоку ответа, «Добавить дату вручения» — фокус
/// на дате вручения.
enum SubmissionFormFocus { none, response, deliveredAt }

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

/// Из плана или «Мои подачи»: подача [submission] записана в дело —
/// [caseEntity] уже с ней.
final class SubmissionAdded extends SubmissionFormResult {
  const SubmissionAdded(this.caseEntity, {required this.submission});

  final Case caseEntity;

  /// Что отправлено — по ней тост «Ответ ждём до D».
  final Submission submission;

  @override
  List<Object?> get props => [caseEntity, submission];
}

/// Из плана или «Мои подачи»: дела больше нет (`404`) — отмечать некуда.
final class SubmissionCaseGone extends SubmissionFormResult {
  const SubmissionCaseGone();

  @override
  List<Object?> get props => const [];
}

/// Из плана или «Мои подачи»: дело завершили на другом устройстве
/// (`409 case_archived`, Д-112) — экран под формой перечитывает дело
/// и открывается только для чтения.
final class SubmissionCaseArchived extends SubmissionFormResult {
  const SubmissionCaseArchived();

  @override
  List<Object?> get props => const [];
}

/// Из «Мои подачи»: подача изменена — [caseEntity] уже с ней.
final class SubmissionUpdated extends SubmissionFormResult {
  const SubmissionUpdated(this.caseEntity);

  final Case caseEntity;

  @override
  List<Object?> get props => [caseEntity];
}

/// Из «Мои подачи»: подача удалена — [caseEntity] уже без неё.
final class SubmissionRemoved extends SubmissionFormResult {
  const SubmissionRemoved(this.caseEntity);

  final Case caseEntity;

  @override
  List<Object?> get props => [caseEntity];
}

/// Из «Мои подачи»: правка или удаление получили `404` — подачи (или
/// дела) больше нет: тост, назад, список перечитать (D63).
final class SubmissionGone extends SubmissionFormResult {
  const SubmissionGone();

  @override
  List<Object?> get props => const [];
}
