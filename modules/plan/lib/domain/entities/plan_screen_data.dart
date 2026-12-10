import 'package:alimony_core/alimony_core.dart';
import 'package:equatable/equatable.dart';
import 'package:plan/domain/entities/plan_block_answer.dart';
import 'package:plan/domain/entities/plan_block_item.dart';
import 'package:plan/domain/entities/plan_block_section.dart';
import 'package:plan/domain/entities/plan_reply_target.dart';
import 'package:plan/domain/entities/submissions_entry.dart';
import 'package:plan/domain/plan_quote.dart';

/// Готовый к показу план S8 — всё, что экран рисует, уже посчитано:
/// основные шаги и разделы спецблоков, статусы строк документов, даты
/// сроков, подсказки о подаче, куда ведёт «Пришёл ответ». Виджеты только
/// форматируют (AG-0015, D73, AG-0044).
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
    required this.mainSteps,
    required this.hasDocuments,
    this.sections = const [],
    this.staleSince,
    this.enforcementStatus,
    this.submissionsEntry,
    this.archivedAt,
    this.archive,
    this.blocks = const [],
    this.blockAnswers = const [],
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

  /// Основные шаги — без `block_id` или с блоком не из банка, подряд по `n`
  /// «Шаг 1…N» (D73, AG-0044).
  final List<PlanStepItem> mainSteps;

  /// Разделы спецблоков под основными шагами — по первому шагу блока
  /// в `steps` (AG-0044); пусто — шагов блоков нет или банка нет.
  final List<PlanBlockSection> sections;

  /// Среди показанных документов плана (`Plan.shownDocuments`, D83) есть
  /// документ из каталога: S8, иначе S8-wait.
  final bool hasDocuments;

  /// План устарел — факты изменились после него (`plan.stale`,
  /// `Case.plan_status`, D63): плашка с «Обновить план». Дата — последнее
  /// изменение дела. `null` — актуален; у прежней версии всегда `null`.
  final DateTime? staleSince;

  /// Статус производства дела — по нему S5 с этого плана выбирает чипсы
  /// (D73).
  final EnforcementStatus? enforcementStatus;

  /// Строка «Мои подачи» под шагами (AG-0023, D73); `null` — подач нет.
  final SubmissionsEntry? submissionsEntry;

  /// Дело завершено — S8 только для чтения (AG-0031, Д-111): баннер, без
  /// «Ситуация изменилась» и «Это не так»; `null` — в работе.
  final DateTime? archivedAt;

  /// Прежняя версия плана — S8 в архиве с S10 (D72, D79, SPEC AG-0046 §4):
  /// шапка «Прежний план» · «{дата} · архив», плашка, «К текущему плану»,
  /// документы без статусов и скачивания; `null` — план хода.
  final PlanVersionArchive? archive;

  /// Строки шита «Что ещё можно сделать» — не начатые и закрытые блоки
  /// (D74, D85); его открывает кнопка после разделов, перед «Мои подачи».
  /// Пусто — кнопки нет: не «Возбуждено», только чтение, банк не
  /// загрузился, все блоки банка в плане.
  final List<PlanBlockItem> blocks;

  /// Ответы пристава по документам шагов спецблоков, в порядке шагов
  /// (AG-0039): по их изменению после возврата на S8 — ход блока. У прежней
  /// версии пусто.
  final List<PlanBlockAnswer> blockAnswers;

  /// Все шаги в порядке экрана: основные, затем разделы.
  List<PlanStepItem> get allSteps => [
    ...mainSteps,
    for (final section in sections) ...section.steps,
  ];

  bool get isArchived => archivedAt != null;

  bool get isArchiveVersion => archive != null;

  /// Только чтение — завершённое дело или прежняя версия: новых ходов
  /// и ответов с этого экрана нет.
  bool get isReadOnly => isArchived || isArchiveVersion;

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
    mainSteps,
    sections,
    hasDocuments,
    staleSince,
    enforcementStatus,
    submissionsEntry,
    archivedAt,
    archive,
    blocks,
    blockAnswers,
  ];
}

/// Шаг плана для показа.
class PlanStepItem extends Equatable {
  const PlanStepItem({
    required this.number,
    required this.title,
    required this.body,
    required this.documents,
    int? planNumber,
    this.condition,
    this.replyTarget,
    this.statusSwitch,
    this.deadline,
    this.dueDate,
    this.deadlineBadge = PlanDeadlineBadge.none,
    this.isSubmitted = false,
    this.overdueDate,
    this.isWait = false,
    this.isPendingBranch = false,
    this.submitHints = const [],
    this.goToBlock,
    this.notes = const [],
    this.checklist = const [],
    this.links = const [],
    this.linkRows = false,
    this.alternatives = const [],
    this.instruction,
    this.howTo,
    this.guideId,
    this.ask,
  }) : planNumber = planNumber ?? number;

  /// Номер на экране: у основных шагов — по порядку среди основных,
  /// в разделе блока — свои 1…N (AG-0044).
  final int number;

  /// Исходный `PlanStep.n` — ключи и ссылки `depends_on_step`; не
  /// показывается. Не задан — равен [number].
  final int planNumber;
  final String title;
  final String body;

  /// Строки документов, которые есть в каталоге, в порядке модели; при
  /// прошедшем сроке — и `overdue_documents` шага с подписью (D83).
  final List<PlanDocumentItem> documents;

  /// Текст условия ветки — плашка над шагом (`condition.text`, при любом
  /// `phase`); `null` — шаг не ветка.
  final String? condition;

  /// «Пришёл ответ» у ветки (D73); `null` — кнопки нет.
  final PlanReplyTarget? replyTarget;

  /// «Изменить статус на «Не возбуждено»» (`switch_status`, К-35 в, D84):
  /// статус, на который шаг меняет статус дела. Старше «Пришёл ответ» —
  /// слот действия один. `null` — действия нет: прежняя версия плана,
  /// дело уже не «Окончено» или значение незнакомое.
  final EnforcementStatus? statusSwitch;

  /// Срок шага; `null` — срока нет.
  final Deadline? deadline;

  /// Посчитанная дата срока (`DeadlineResolver`); `null` — срок относительный.
  final DateTime? dueDate;

  /// Бейдж срока — у шага с посчитанной датой (D74): `wait` — «ОТВЕТ ДО»,
  /// другой вид — «ПОДАТЬ ДО»; срок прошёл у шага с `overdue_documents` —
  /// «Срок подачи прошёл» (D83). С бейджем строки срока под телом нет:
  /// дата названа в нём.
  final PlanDeadlineBadge deadlineBadge;

  /// Все документы шага поданы по этому плану (`submitted`): бейджа срока
  /// нет, в «ближайший срок» шаг не идёт. Шаг без документов — `false`.
  final bool isSubmitted;

  /// Прошедшая дата срока шага не `wait`, который не подан: бейдж шага
  /// по-прежнему как у непосчитанного (⏳ Q42), дата — только для подписи
  /// раздела «Срок подачи прошёл» (AG-0044). У прежней версии `null`.
  final DateTime? overdueDate;

  /// Шаг `wait`: ответ ещё может прийти — раздел с ним не «Все шаги
  /// выполнены» (AG-0044, ревью).
  final bool isWait;

  /// Ветка (`condition`), которая ещё не наступила: свой срок есть —
  /// он не посчитан; срока нет — ответа по документу шага `depends_on_step`
  /// нет и срок ожидания в группе не истёк. Для раздела — как ожидание:
  /// ни «к подаче», ни «срок прошёл», ни раскрытие, и «выполнено» не даёт
  /// (D77, ревью). Вид самого шага не меняет.
  final bool isPendingBranch;

  /// Подсказки о подаче над шагом, ОСП перед судом (AG-0044); пусто — нет.
  final List<PlanSubmitHint> submitHints;

  /// «Перейти к блоку «…»» (`go_to_block`); `null` — перехода нет.
  final PlanBlockLink? goToBlock;

  /// Плашки внутри шага — `steps[].warnings[]` в порядке модели (D74).
  final List<PlanStepNote> notes;

  /// Пункты чек-листа клиента по `checklist_id`; пусто — чек-листа нет
  /// или id нет в банке.
  final List<String> checklist;

  /// «Открыть сайт» — без [StepLink.unknown] и повторов; у инструкции-плашки
  /// к ним добавлен её сайт (D82).
  final List<StepLink> links;

  /// У хотя бы одной ссылки шага есть условие («если алименты в ТДС»):
  /// все ссылки — строками `SiteRow` столбиком, иначе `SiteButton` в строку
  /// (SPEC AG-0047 §7).
  final bool linkRows;

  /// Короткая инструкция клиента — текст плашки в шаге (`howto_id`, D82);
  /// `null` — нет или инструкция с шагами ([howTo]).
  final String? instruction;

  /// Пошаговая инструкция клиента — кнопка и шит (`howto_id`, D82); `null` —
  /// нет или инструкция короткая ([instruction]).
  final PlanHowToItem? howTo;

  /// Справочный PDF клиента по ссылке шага (`admin_claim_guide`, D83) —
  /// строка `GuideFileRow`; `null` — файла нет. Состояние скачивания —
  /// у `PlanBloc`, не здесь: оно меняется без перезагрузки плана.
  final String? guideId;

  /// Выбор пути «или»; пусто — выбора нет.
  final List<PlanAlternativeItem> alternatives;

  /// Кнопка шага-отметки (`PlanStep.ask`, D89) — S7 блока с вопросами
  /// «по кнопке»; `null` — кнопки нет: шаг не отметка, блока нет в банке
  /// или прежняя версия плана.
  final PlanStepAsk? ask;

  bool get showsBadge => deadlineBadge != PlanDeadlineBadge.none;

  @override
  List<Object?> get props => [
    number,
    planNumber,
    title,
    body,
    documents,
    condition,
    replyTarget,
    statusSwitch,
    deadline,
    dueDate,
    deadlineBadge,
    isSubmitted,
    overdueDate,
    isWait,
    isPendingBranch,
    submitHints,
    goToBlock,
    notes,
    checklist,
    links,
    linkRows,
    alternatives,
    instruction,
    howTo,
    guideId,
    ask,
  ];
}

/// Шаг-отметка «по кнопке» (D89): блок и вопросы `on_demand` для S7
/// и ответы, которые уже отмечены (AG-0054, SPEC §1).
class PlanStepAsk extends Equatable {
  const PlanStepAsk({
    required this.blockId,
    required this.questionIds,
    this.answers = const [],
  });

  final String blockId;
  final List<String> questionIds;

  /// «Вы отметили»: вопросы набора отметки, видимые по `show_if` и
  /// отвеченные в фактах дела, в порядке банка. Пусто — «Отметить».
  final List<PlanAskAnswer> answers;

  @override
  List<Object?> get props => [blockId, questionIds, answers];
}

/// Строка «Вы отметили»: вопрос банка и отмеченный вариант. Дата под «Да»
/// есть — экран пишет «{dateLabel}: {дата}» вместо [option] (SPEC §1); без
/// подписи раскрытия в банке — подпись приложения, как у поля даты S7.
class PlanAskAnswer extends Equatable {
  const PlanAskAnswer({
    required this.question,
    required this.option,
    this.dateLabel,
    this.date,
  });

  /// Текст вопроса банка как есть.
  final String question;

  /// Подпись варианта без точки на конце; у варианта с датой, когда даты
  /// нет, — без подсказки «— укажите дату» (решение 03.12).
  final String option;

  /// Подпись раскрытия `date` (`follow_up.label`); `null` — в банке её нет.
  final String? dateLabel;

  /// Дата под «Да» — календарный день; `null` — даты нет.
  final DateTime? date;

  @override
  List<Object?> get props => [question, option, dateLabel, date];
}

/// Пошаговая инструкция клиента для шита (D82): подпись кнопки, шапка,
/// шаги с цитатами — данные дела уже подставлены ([PlanQuote]).
class PlanHowToItem extends Equatable {
  const PlanHowToItem({
    required this.title,
    required this.steps,
    this.subtitle,
    this.note,
    this.link,
  });

  /// Подпись кнопки `HowToRow`.
  final String title;

  /// Подзаголовок шита.
  final String? subtitle;
  final List<PlanHowToStep> steps;

  /// Строка-совет под шагами.
  final String? note;

  /// Сайт кнопки внизу шита; `null` — кнопки нет (нет id или незнакомый).
  final StepLink? link;

  @override
  List<Object?> get props => [title, subtitle, steps, note, link];
}

/// Шаг шита: текст и цитата для копирования.
class PlanHowToStep extends Equatable {
  const PlanHowToStep({required this.text, this.quote});

  final String text;

  /// Цитата с подставленными ФИО и ОСП дела; `null` — цитаты нет.
  final PlanQuoteText? quote;

  @override
  List<Object?> get props => [text, quote];
}

/// Вид бейджа срока шага (D74).
enum PlanDeadlineBadge {
  /// Даты нет — срок строкой под телом или срока нет.
  none,

  /// «ОТВЕТ ДО» — ждём вторую сторону, шаг `wait`.
  reply,

  /// «ПОДАТЬ ДО» — срок самого взыскателя, шаг другого вида.
  submit,

  /// «Срок подачи прошёл» — пилюля error: срок шага с `overdue_documents`
  /// раньше сегодняшнего, в шаге появились документы на этот случай (D83).
  /// У остальных шагов прошедший срок — как непосчитанный (⏳ Q42).
  overdue,
}

/// Вид плашки шага по `warnings[].code` (D74) или по тону плашки банка
/// (D82).
enum PlanStepNoteKind {
  /// `lawyer_required` или плашка банка tone `lawyer` — жёлтая плашка
  /// с «Обратиться к юристу».
  lawyer,

  /// `state_fee`, `admin_claim_state_fee` — госпошлина.
  stateFee,

  /// Код вне перечня или нейтральная плашка банка — справка: текст
  /// не теряем.
  other,

  /// «Срок ещё не истёк» (`not_before`, D89): заголовок «Срок по закону —
  /// до {until}» собирает экран, текст — клиента (`not_expired_yet`).
  notExpiredYet,
}

/// Плашка шага: вид, заголовок и текст. Текст — модели (D6, D74) или
/// клиента из банка по коду (D82); [title] `null` — у юриста «Нужна помощь
/// юриста», у справки без заголовка.
class PlanStepNote extends Equatable {
  const PlanStepNote({
    required this.kind,
    required this.text,
    this.title,
    this.until,
  });

  final PlanStepNoteKind kind;
  final String? title;
  final String text;

  /// Дата `not_before` — у [PlanStepNoteKind.notExpiredYet].
  final DateTime? until;

  @override
  List<Object?> get props => [kind, title, text, until];
}

/// Вариант «или» для показа: документы — строки каталога, как у шага.
class PlanAlternativeItem extends Equatable {
  const PlanAlternativeItem({
    required this.title,
    required this.body,
    required this.documents,
  });

  final String title;
  final String body;
  final List<PlanDocumentItem> documents;

  @override
  List<Object?> get props => [title, body, documents];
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
    this.isOverdueOnly = false,
  });

  final String templateId;

  /// Название из каталога.
  final String title;

  final PlanDocumentStatus status;

  /// Документ из `overdue_documents` шага — показан, потому что срок прошёл
  /// (ходатайство о восстановлении срока, D83): подпись под строкой.
  final bool isOverdueOnly;

  @override
  List<Object?> get props => [templateId, title, status, isOverdueOnly];
}

/// S8 в архиве: какая версия и есть ли действующая. Номер действующей
/// на экране не показывается — слова «версия» на S8 в архиве нет (D79).
class PlanVersionArchive extends Equatable {
  const PlanVersionArchive({required this.version, this.currentTurnId});

  final int version;

  /// Ход действующей версии — плашка «Сейчас действует обновлённый»,
  /// «Открыть» и «К текущему плану»; `null` — её нет в журнале, переходов
  /// нет.
  final String? currentTurnId;

  @override
  List<Object?> get props => [version, currentTurnId];
}
