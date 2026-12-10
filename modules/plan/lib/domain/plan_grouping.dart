import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/case_data.dart';
import 'package:plan/domain/entities/plan_block_answer.dart';
import 'package:plan/domain/entities/plan_block_section.dart';
import 'package:plan/domain/entities/plan_reply_target.dart';
import 'package:plan/domain/entities/plan_screen_data.dart';
import 'package:plan/domain/entities/submissions_entry.dart';
import 'package:plan/domain/plan_ask_answers.dart';
import 'package:plan/domain/plan_blocks.dart';
import 'package:plan/domain/plan_guides.dart';
import 'package:plan/domain/plan_quote.dart';
import 'package:reference/reference.dart';

/// План хода → [PlanScreenData]: чистые функции логики показа S8 (AG-0015).
///
/// - Шаги — подряд по `n` (D73, Q37 закрыт): `phase` не читается. Шаг
///   с `condition` — ветка: плашка условия при любом `phase`.
/// - Разделы спецблоков (AG-0044): шаги с `block_id` из банка — разделом
///   по блоку, порядок разделов — по первому шагу блока; остальные шаги —
///   основные. Нумерация на экране своя у основных и у каждого раздела
///   (`number`), исходный `n` — `planNumber`. Подпись шапки — первая
///   подходящая: прошедший срок подачи (самый ранний) → ближайший «ПОДАТЬ
///   ДО» → ближайший «ОТВЕТ ДО» → все шаги с документами поданы и шага
///   `wait` нет → число шагов; в архиве — всегда число. Раскрыт по
///   умолчанию — есть неподанный шаг с документами, «ПОДАТЬ ДО» или
///   прошедший срок; в архиве — всегда. Ветка, которая ещё не наступила
///   (`isPendingBranch`), — как ожидание: в подпись и раскрытие не идёт
///   и не даёт «выполнено» (D77, ревью). Ветка наступила: свой срок
///   от отказа (`from: refusal`) — когда он посчитан; другого срока
///   (в том числе от вручения) или срока нет — когда пришёл ответ
///   по любому документу шага `depends_on_step` (любая подача дела,
///   `PlanSubmissions.latest`) или в группе истёк срок ожидания (дата шага
///   `wait` раньше сегодняшней).
/// - Подсказка о подаче (AG-0044, D89) — в каждой группе (основные шаги,
///   каждый раздел) по адресату `CatalogItem.addressee`: `court` — суд;
///   линия ФССП (`osp`, `ufssp`, `fssp`), `unknown` и `null` — ОСП;
///   прокуратура, ФНС и прочие (`prosecutor`, `fns`, `other`) — без
///   подсказки: у них не 13 дней, а «до 30 дней» текстом шага. Над первым
///   шагом группы с документом этого адресата (документы «или» в счёт), ОСП
///   перед судом. ОСП в разделе блока с плашкой `submit_hint` в банке — её
///   текст (157 УК, «Арест»); в основных шагах плана «Не возбуждено»
///   (`algorithm: not_opened`) над документом не-жалобой — вариант
///   «6 рабочих дней» (возбуждение ИП).
///   В архиве — так же; S8-wait (документов из каталога в плане нет) — без
///   подсказок.
/// - Шаг-отметка (D89): `ask` шага блока из банка — кнопка S7 с вопросами
///   «по кнопке»; у прежней версии кнопки нет. «Жаловаться можно с»
///   (`not_before`) — дата посчитана и сегодня не позже неё, документы шага
///   не поданы — первой в плашках шага `not_expired_yet` блока шага; иначе
///   плашки нет. У шага с прошедшим сроком и ходатайством (D83) —
///   последней плашка `overdue_motion` блока шага.
/// - «Пришёл ответ» у ветки — по первому документу из каталога шага
///   `condition.depends_on_step`; подача по нему не раньше дня плана
///   (`PlanSubmissions.latestSince` с `id`, как ПОДАНО у строки, D62, D63) —
///   её правка, нет — S9 «Отметить»: старую подачу ответ этого плана
///   не перезапишет. Шага нет, документа нет или прежняя версия — кнопки нет.
/// - Ответы по шагам спецблоков (AG-0039) — последняя подача этого плана
///   с ответом по каждому документу шага блока из банка, в порядке шагов;
///   у прежней версии нет. По их изменению S8 запускает ход блока.
/// - «План устарел» — `staleSince` от вызывающего; у прежней версии нет.
/// - Статус строки: нет шаблона — `noTemplate`; подан не раньше дня плана
///   (`PlanSubmissions.latestSince`, D62) — `submitted`; `missing_fields`
///   не пуст — `missing`; иначе `ready`. `submitted` важнее `missing`:
///   отметить можно только собранный документ, а `missing_fields` плана
///   мог устареть. `template_id`, которого нет в каталоге, скрыт.
/// - Дата срока — [DeadlineResolver]. Дата раньше сегодняшней — как
///   непосчитанная: бейджа нет, срок относительный (⏳ Q42). Вид бейджа — из
///   вида шага (D74): `wait` с датой — «ОТВЕТ ДО», другой вид с датой —
///   «ПОДАТЬ ДО»; «ближайший срок» — минимальная из оставшихся. Все
///   документы шага поданы — бейджа нет, срок строкой, в «ближайший» шаг
///   не идёт: своё взыскатель уже сделал.
/// - Прежняя версия (S8 в архиве, D72) — сроки только относительные: дат,
///   бейджа и ближайшего срока нет. Подачи и ответы на день той версии
///   неизвестны, а по нынешнему делу срок был бы не тот (ревью AG-0033).
/// - Спецблоки (D74) — по банку `bank`: раздел блока, «Перейти к блоку»,
///   список «Что ещё можно сделать» ([PlanBlocks]) — только при
///   «Возбуждено», не в завершённом деле и не на прежней версии. Банка
///   нет — ни разделов, ни списка: все шаги основные.
/// - Содержимое шага (D74): плашки по `warnings[].code` (незнакомый код —
///   нейтральная справка), чек-лист из банка по `checklist_id` (id нет —
///   без чек-листа), сайты без `unknown`, варианты «или» со строками
///   документов из каталога — по тем же правилам статуса, что у шага.
/// - Тексты клиента по id (D82): код `warnings[]` из `notes` банка — плашка
///   с заголовком, текстом и тоном банка, текст модели не показывается;
///   `howto_id` из `instructions` банка — без шагов плашка в шаге (её сайт —
///   к сайтам шага), с шагами — кнопка и шит, в цитатах подставлены данные
///   дела ([PlanQuote]). Поиск — блок шага, затем весь банк; нет — слота нет.
///   Есть ссылка с условием ([linksWithCondition]) — ссылки строками.
///   В архиве и завершённом деле — так же: это справка (SPEC AG-0047 §9).
/// - Даты из ответов спецблоков (D83, D89): сроки `from: last_reply`,
///   `arrest_imposed`, `appraisal_done`, `ruling_received` — от [DeadlineAnchors]
///   вызывающего (из сырых фактов, `CaseDeadlineAnchors`).
/// - Административный иск (D83): у шага
///   с `overdue_documents` прошедший срок — бейдж «Срок подачи прошёл»
///   и эти документы с подписью в строках шага, иначе их нет — ни в шаге,
///   ни в метрике документов (`Plan.shownDocuments`, общая с S3). Ссылка
///   `admin_claim_guide` — не сайт, а PDF шага ([PlanGuides]).
///   Предупреждения блока (`Plan.blocks[].warnings`) — первыми в разделе:
///   код из `notes` банка — заголовок и текст клиента, кода нет и текст
///   модели пустой — предупреждения нет. У `pretrial_not_passed` кнопка
///   «Сначала подать жалобы» — к первому основному шагу с жалобой
///   (`complaint_*` из каталога, свои документы или «или»); такого нет
///   или только чтение — без кнопки (⏳ К-40).
abstract final class PlanGrouping {
  /// Код предупреждения «Досудебный этап не пройден» (правило 1, К-10).
  static const String pretrialNotPassed = 'pretrial_not_passed';

  /// Префикс жалоб каталога — цель «Сначала подать жалобы».
  static const String _complaintPrefix = 'complaint_';

  /// Коды `notes`, которые читает только приложение (D89).
  static const String submitHintCode = 'submit_hint';
  static const String notExpiredYetCode = 'not_expired_yet';
  static const String overdueMotionCode = 'overdue_motion';

  /// Коды, которые читает только приложение: в `warnings[]` шага и блока
  /// их не бывает — модель их не ставит, валидатор отбрасывает; пришли —
  /// пропускаются, чтобы не подтянуть чужой текст из банка (ревью AG-0054).
  static const Set<String> _appOnlyCodes = {
    submitHintCode,
    notExpiredYetCode,
    overdueMotionCode,
  };

  static PlanScreenData build({
    required Plan plan,
    required String caseTitle,
    required Facts facts,
    required Catalog catalog,
    required DeadlineResolver resolver,
    required DateTime today,
    SubmissionsEntry? submissionsEntry,
    DateTime? archivedAt,
    PlanVersionArchive? archive,
    DateTime? staleSince,
    QuestionBank? bank,
    DeadlineAnchors anchors = const DeadlineAnchors(),
    RawFacts rawFacts = RawFacts.empty,
  }) {
    final steps = [...plan.steps]..sort((a, b) => a.n.compareTo(b.n));
    final isArchive = archive != null;
    final isReadOnly = isArchive || archivedAt != null;
    final (:main, :byBlock) = _split(steps, bank);
    final _Context context = (
      plan: plan,
      facts: facts,
      catalog: catalog,
      resolver: resolver,
      today: today,
      isArchive: isArchive,
      bank: bank,
      anchors: anchors,
      rawFacts: rawFacts,
    );
    // Метрика и S8-wait — по показанным документам (D83, ревью): ходатайство
    // на прошедший срок в счёт, только когда шаг его показывает.
    final documentCount = plan
        .shownDocuments(
          isOverdueShown: (step) => _isPast(_resolved(step, context), today),
        )
        .where((document) => catalog[document.templateId] != null)
        .length;
    List<PlanStepItem> group(List<PlanStep> groupSteps, {String? blockId}) {
      final waitExpired = _waitExpired(groupSteps, context);
      final blockHint = PlanBlocks.ownNoteOf(submitHintCode, blockId, bank);

      return _group(
        groupSteps,
        item: (step, number, submitHints) => _item(step, context, (
          number: number,
          submitHints: submitHints,
          waitExpired: waitExpired,
        )),
        hints: (step) => _hintsOf(
          step,
          catalog,
          ospHint: switch (blockHint) {
            final note? => PlanSubmitHint.block(note.text),
            null => null,
          },
          // По плану, а не по статусу дела: план «Окончено» после смены
          // статуса (D84) и прежняя версия «Не возбуждено» — как были (ревью).
          isNotOpened:
              blockId == null && plan.algorithm == PlanAlgorithm.notOpened,
        ),
        // S8-wait — подавать нечего, подсказок нет (SPEC AG-0044 §6).
        withHints: documentCount > 0,
      );
    }

    final mainItems = group(main);
    final complaintStep = isReadOnly ? null : _firstComplaintStep(mainItems);
    final sections = [
      for (final MapEntry(key: blockId, value: block) in byBlock.entries)
        _section(
          (id: blockId, title: block.title),
          group(block.steps, blockId: blockId),
          isArchive: isArchive,
          warnings: _blockWarnings(
            blockId,
            plan,
            bank,
            complaintStep: complaintStep,
          ),
        ),
    ];
    final items = [
      ...mainItems,
      for (final section in sections) ...section.steps,
    ];
    // Поданный шаг (AG-0038, ревью) — срок взыскателя уже не ближайший.
    final dates = [
      for (final item in items)
        if (!item.isSubmitted) ?item.dueDate,
    ]..sort();
    final enforcementStatus = facts.enforcement?.status;

    return PlanScreenData(
      algorithm: plan.algorithm,
      caseTitle: caseTitle,
      createdAt: plan.createdAt,
      summary: plan.summary,
      stepCount: plan.steps.length,
      documentCount: documentCount,
      nearestDeadline: dates.firstOrNull,
      warnings: [for (final warning in plan.warnings) warning.text],
      assumptions: plan.assumptions,
      mainSteps: List.unmodifiable(mainItems),
      sections: List.unmodifiable(sections),
      // По каталогу, а не по сырому списку: документы, которых в каталоге
      // нет, не показываются — план из одних таких — S8-wait, а не «0 документов».
      hasDocuments: documentCount > 0,
      submissionsEntry: submissionsEntry,
      archivedAt: archivedAt,
      archive: archive,
      staleSince: archive == null ? staleSince : null,
      enforcementStatus: enforcementStatus,
      blocks: bank == null
          ? const []
          : PlanBlocks.list(
              plan,
              bank,
              showList:
                  archive == null &&
                  archivedAt == null &&
                  enforcementStatus == EnforcementStatus.active,
            ),
      blockAnswers: archive == null
          ? _blockAnswers(steps, plan: plan, facts: facts, bank: bank)
          : const [],
    );
  }

  static List<PlanBlockAnswer> _blockAnswers(
    List<PlanStep> steps, {
    required Plan plan,
    required Facts facts,
    required QuestionBank? bank,
  }) {
    final seen = <(String, String)>{};

    return List.unmodifiable([
      for (final step in steps)
        if (bank?.block(step.blockId) != null)
          for (final templateId in step.documents)
            if (_blockAnswer(step, templateId, plan: plan, facts: facts)
                case final answer?
                when seen.add((answer.blockId, answer.templateId)))
              answer,
    ]);
  }

  /// Ответ по документу [templateId] шага блока — подача этого плана
  /// с ответом; `null` — подачи нет или ответа ещё нет.
  static PlanBlockAnswer? _blockAnswer(
    PlanStep step,
    String templateId, {
    required Plan plan,
    required Facts facts,
  }) {
    final blockId = step.blockId;
    final submission = PlanSubmissions.latestSince(
      facts.submissions,
      templateId,
      plan.createdAt,
    );
    if (blockId == null ||
        submission == null ||
        submission.response == SubmissionResponse.none) {
      return null;
    }

    return PlanBlockAnswer(
      blockId: blockId,
      templateId: templateId,
      stepNumber: step.n,
      response: submission.response,
      responseAt: submission.responseAt,
      refusalKind: submission.refusalKind,
    );
  }

  /// Шаги одной группы — основные или один раздел: номера 1…N и подсказки
  /// о подаче над первым шагом своего адресата.
  static List<PlanStepItem> _group(
    List<PlanStep> steps, {
    required PlanStepItem Function(
      PlanStep step,
      int number,
      List<PlanSubmitHint> submitHints,
    )
    item,
    required List<PlanSubmitHint> Function(PlanStep step) hints,
    required bool withHints,
  }) {
    // Подсказка ОСП в группе одна — какого бы она ни была варианта.
    final placed = <PlanSubmitHintKind>{};

    return [
      for (final (index, step) in steps.indexed)
        item(step, index + 1, [
          if (withHints)
            for (final hint in hints(step))
              if (placed.add(_slotOf(hint.kind))) hint,
        ]),
    ];
  }

  /// Место подсказки в группе: варианты ОСП делят одно.
  static PlanSubmitHintKind _slotOf(PlanSubmitHintKind kind) => switch (kind) {
    PlanSubmitHintKind.court => PlanSubmitHintKind.court,
    PlanSubmitHintKind.osp ||
    PlanSubmitHintKind.ospNotOpened ||
    PlanSubmitHintKind.block => PlanSubmitHintKind.osp,
  };

  /// Основные шаги и шаги блоков из банка по `block_id`; порядок вставки
  /// блоков — порядок их первых шагов.
  static ({
    List<PlanStep> main,
    Map<String, ({String title, List<PlanStep> steps})> byBlock,
  })
  _split(List<PlanStep> steps, QuestionBank? bank) {
    final main = <PlanStep>[];
    final byBlock = <String, ({String title, List<PlanStep> steps})>{};
    for (final step in steps) {
      final block = bank?.block(step.blockId);
      if (block == null) {
        main.add(step);
        continue;
      }
      (byBlock[block.id] ??= (title: block.title, steps: [])).steps.add(step);
    }

    return (main: main, byBlock: byBlock);
  }

  /// Подсказки по адресатам документов шага и его вариантов «или» из
  /// каталога — ОСП перед судом; документов нет — пусто. [ospHint] — текст
  /// блока вместо ОСП; [isNotOpened] — «Не возбуждено» в основных шагах.
  static List<PlanSubmitHint> _hintsOf(
    PlanStep step,
    Catalog catalog, {
    required PlanSubmitHint? ospHint,
    required bool isNotOpened,
  }) {
    PlanSubmitHint? hintOf(String id) => switch (catalog[id]?.addressee) {
      CatalogAddressee.court => PlanSubmitHint.court,
      CatalogAddressee.prosecutor ||
      CatalogAddressee.fns ||
      CatalogAddressee.other => null,
      _ when catalog[id] == null => null,
      _ when ospHint != null => ospHint,
      _ when isNotOpened && !id.startsWith(_complaintPrefix) =>
        PlanSubmitHint.ospNotOpened,
      _ => PlanSubmitHint.osp,
    };

    final hints = {
      for (final id in [
        ...step.documents,
        for (final alternative in step.alternatives) ...alternative.documents,
      ])
        ?hintOf(id),
    };

    return [
      ...hints.where((hint) => hint.kind != PlanSubmitHintKind.court),
      ...hints.where((hint) => hint.kind == PlanSubmitHintKind.court),
    ];
  }

  /// Первый основной шаг с жалобой из каталога — свои документы или
  /// документы «или»; исходный `n`. Нет — `null` (⏳ К-40).
  static int? _firstComplaintStep(List<PlanStepItem> mainSteps) {
    bool isComplaint(PlanDocumentItem document) =>
        document.templateId.startsWith(_complaintPrefix);

    return mainSteps
        .where(
          (step) =>
              step.documents.any(isComplaint) ||
              step.alternatives.any(
                (alternative) => alternative.documents.any(isComplaint),
              ),
        )
        .firstOrNull
        ?.planNumber;
  }

  /// Предупреждения блока из `Plan.blocks[].warnings` (D83): код из `notes`
  /// банка — заголовок и текст клиента, текст модели не показывается; кода
  /// в банке нет — текст модели без заголовка, пустой — предупреждения нет.
  static List<PlanBlockWarning> _blockWarnings(
    String blockId,
    Plan plan,
    QuestionBank? bank, {
    required int? complaintStep,
  }) => [
    for (final block in plan.blocks)
      if (block.blockId == blockId)
        for (final warning in block.warnings)
          if (!_appOnlyCodes.contains(warning.code))
            if (PlanBlocks.blockNoteOf(warning.code, blockId, bank)
                case final fixed?)
              PlanBlockWarning(
                code: warning.code,
                title: fixed.title,
                text: fixed.text,
                complaintStep: warning.code == pretrialNotPassed
                    ? complaintStep
                    : null,
              )
            else if (warning.text.trim().isNotEmpty)
              PlanBlockWarning(code: warning.code, text: warning.text),
  ];

  /// Раздел блока: подпись и раскрытие по умолчанию — по его шагам.
  static PlanBlockSection _section(
    ({String id, String title}) block,
    List<PlanStepItem> steps, {
    required bool isArchive,
    List<PlanBlockWarning> warnings = const [],
  }) {
    final (id: blockId, :title) = block;
    if (isArchive) {
      return PlanBlockSection(
        blockId: blockId,
        title: title,
        steps: steps,
        caption: const PlanSectionCaption(PlanSectionCaptionKind.count),
        expandedByDefault: true,
        warnings: warnings,
      );
    }

    DateTime? earliest(Iterable<DateTime?> dates) =>
        (dates.nonNulls.toList()..sort()).firstOrNull;

    // Ветка, которая ещё не наступила, действия не требует и не выполнена.
    final active = steps.where((step) => !step.isPendingBranch).toList();
    final overdue = earliest(active.map((step) => step.overdueDate));
    final submitBy = earliest([
      for (final step in active)
        if (step.deadlineBadge == PlanDeadlineBadge.submit) step.dueDate,
    ]);
    final replyBy = earliest([
      for (final step in active)
        if (step.deadlineBadge == PlanDeadlineBadge.reply) step.dueDate,
    ]);
    final withDocuments = active.where(_hasDocuments).toList();
    // Ожидание — ответ ещё может прийти, «выполнено» рано (ревью); ветка,
    // которая ещё не наступила, — так же (ревью итерации 2).
    final isDone =
        withDocuments.isNotEmpty &&
        withDocuments.every((step) => step.isSubmitted) &&
        !active.any((step) => step.isWait) &&
        !steps.any((step) => step.isPendingBranch);
    final caption = switch ((overdue, submitBy, replyBy)) {
      (final date?, _, _) => PlanSectionCaption(
        PlanSectionCaptionKind.overdue,
        date,
      ),
      (null, final date?, _) => PlanSectionCaption(
        PlanSectionCaptionKind.submitBy,
        date,
      ),
      (null, null, final date?) => PlanSectionCaption(
        PlanSectionCaptionKind.replyBy,
        date,
      ),
      _ when isDone => const PlanSectionCaption(PlanSectionCaptionKind.done),
      _ => const PlanSectionCaption(PlanSectionCaptionKind.count),
    };

    return PlanBlockSection(
      blockId: blockId,
      title: title,
      steps: steps,
      caption: caption,
      // Нужно действие: срок прошёл, есть «ПОДАТЬ ДО» или неподанные
      // документы.
      expandedByDefault:
          overdue != null ||
          submitBy != null ||
          withDocuments.any((step) => !step.isSubmitted),
      warnings: warnings,
    );
  }

  /// У шага есть строки документов — свои или вариантов «или».
  static bool _hasDocuments(PlanStepItem step) =>
      step.documents.isNotEmpty ||
      step.alternatives.any((alternative) => alternative.documents.isNotEmpty);

  /// Дата срока шага: нет срока или прежняя версия — `null` (D72).
  static DateTime? _resolved(PlanStep step, _Context context) {
    final deadline = step.deadline;
    if (deadline == null || context.isArchive) return null;

    return context.resolver.resolve(
      deadline,
      context.facts,
      anchors: context.anchors,
    );
  }

  static bool _isPast(DateTime? resolved, DateTime today) =>
      resolved != null && resolved.isBefore(today);

  static PlanStepItem _item(PlanStep step, _Context context, _Place place) {
    final (
      :plan,
      :facts,
      :catalog,
      resolver: _,
      :today,
      :isArchive,
      :bank,
      anchors: _,
      :rawFacts,
    ) = context;
    final (:number, :submitHints, :waitExpired) = place;
    final deadline = step.deadline;
    final resolved = _resolved(step, context);
    final isPast = _isPast(resolved, today);
    final dueDate = isPast ? null : resolved;
    List<PlanDocumentItem> documentsOf(
      List<String> ids, {
      bool isOverdueOnly = false,
    }) => [
      for (final id in ids)
        if (catalog[id] case final item?)
          _document(item, context, isOverdueOnly: isOverdueOnly),
    ];
    // Документы на прошедший срок (D83) — только когда он прошёл: срок
    // не посчитан или ещё идёт — их нет, в «Скачать все» тоже.
    final isOverdue = isPast && step.overdueDocuments.isNotEmpty;
    final documents = [
      ...documentsOf(step.documents),
      if (isOverdue) ...documentsOf(step.overdueDocuments, isOverdueOnly: true),
    ];
    final (:instruction, :howTo, :links, :notes, :guideId) = _help(
      step,
      bank,
      facts,
    );
    final notBefore = isArchive ? null : _resolvedNotBefore(step, context);
    // Все документы шага поданы — звать «ПОДАТЬ ДО» больше не к чему:
    // бейджа нет, срок — тихой строкой «до {дата}» (ревью AG-0038).
    final isSubmitted =
        documents.isNotEmpty &&
        documents.every(
          (document) => document.status == PlanDocumentStatus.submitted,
        );

    return PlanStepItem(
      number: number,
      planNumber: step.n,
      title: step.title,
      body: step.body,
      documents: documents,
      isSubmitted: isSubmitted,
      condition: step.condition?.text,
      replyTarget: isArchive
          ? null
          : _replyTarget(step, plan: plan, facts: facts, catalog: catalog),
      statusSwitch: isArchive ? null : _statusSwitch(step, facts),
      deadline: deadline,
      dueDate: dueDate,
      deadlineBadge: switch ((isSubmitted, isOverdue)) {
        (true, _) => PlanDeadlineBadge.none,
        (false, true) => PlanDeadlineBadge.overdue,
        (false, false) => badgeOf(step.kind, dueDate),
      },
      overdueDate: _overdueDate(
        step,
        isPast ? resolved : null,
        isSubmitted: isSubmitted,
      ),
      isWait: step.kind == StepKind.wait,
      // Свой срок — доказательство наступления, только если он от отказа:
      // от вручения заявления срок считается и тогда, когда ветка
      // не понадобится (ревью AG-0044, итерация 3).
      isPendingBranch:
          step.condition != null &&
          !(deadline?.from == DeadlineFrom.refusal
              ? resolved != null
              : waitExpired ||
                    _replyArrived(
                      step,
                      plan: plan,
                      facts: facts,
                      catalog: catalog,
                    )),
      submitHints: submitHints,
      // Из архива и завершённого дела новых ходов нет — перехода тоже.
      goToBlock: isArchive ? null : PlanBlocks.linkOf(step, plan, bank),
      notes: [
        if (!isSubmitted && notBefore != null && !notBefore.isBefore(today))
          ?_notBeforeNote(step, bank, notBefore),
        ...notes,
        if (isOverdue) ?_fixedNote(overdueMotionCode, step, bank),
      ],
      ask: isArchive ? null : _askOf(step, bank, rawFacts),
      checklist: PlanBlocks.checklistOf(step, bank),
      links: links,
      linkRows: links.any(linksWithCondition.contains),
      instruction: instruction,
      howTo: howTo,
      guideId: guideId,
      alternatives: [
        for (final alternative in step.alternatives)
          PlanAlternativeItem(
            title: alternative.title,
            body: alternative.body,
            documents: documentsOf(alternative.documents),
          ),
      ],
    );
  }

  /// «Жаловаться можно с» (`not_before`, D89) — дата по тем же правилам,
  /// что у срока шага; нет или не посчитана — `null`.
  static DateTime? _resolvedNotBefore(PlanStep step, _Context context) =>
      switch (step.notBefore) {
        final notBefore? => context.resolver.resolve(
          notBefore,
          context.facts,
          anchors: context.anchors,
        ),
        null => null,
      };

  /// Плашка клиента по коду, который читает только приложение (D89), —
  /// из `notes` блока шага; нет — `null`.
  static PlanStepNote? _fixedNote(
    String code,
    PlanStep step,
    QuestionBank? bank,
  ) => switch (PlanBlocks.ownNoteOf(code, step.blockId, bank)) {
    final note? => PlanStepNote(
      kind: note.tone == BlockNoteTone.lawyer
          ? PlanStepNoteKind.lawyer
          : PlanStepNoteKind.other,
      title: note.title,
      text: note.text,
    ),
    null => null,
  };

  /// «Срок ещё не истёк» (`not_before`, D89): плашка клиента своего блока
  /// с датой — заголовок «Срок по закону — до …» собирает экран (AG-0054).
  static PlanStepNote? _notBeforeNote(
    PlanStep step,
    QuestionBank? bank,
    DateTime until,
  ) => switch (PlanBlocks.ownNoteOf(notExpiredYetCode, step.blockId, bank)) {
    final note? => PlanStepNote(
      kind: PlanStepNoteKind.notExpiredYet,
      title: note.title,
      text: note.text,
      until: until,
    ),
    null => null,
  };

  /// Кнопка шага-отметки (D89): вопросы `ask` у шага блока из банка и уже
  /// отмеченные ответы из фактов дела (AG-0054, SPEC §1).
  static PlanStepAsk? _askOf(
    PlanStep step,
    QuestionBank? bank,
    RawFacts rawFacts,
  ) {
    final blockId = step.blockId;
    if (bank == null ||
        step.ask.isEmpty ||
        blockId == null ||
        bank.block(blockId) == null) {
      return null;
    }

    return PlanStepAsk(
      blockId: blockId,
      questionIds: step.ask,
      answers: PlanAskAnswers.of(
        bank: bank,
        blockId: blockId,
        ask: step.ask,
        facts: rawFacts,
      ),
    );
  }

  /// В группе истёк срок ожидания: посчитанная дата шага `wait` раньше
  /// сегодняшней — ждать больше нечего, ветки без срока от отказа наступают
  /// (D77, правило показа, не юридическое). В архиве дат нет.
  static bool _waitExpired(List<PlanStep> steps, _Context context) {
    return steps.any(
      (step) =>
          step.kind == StepKind.wait &&
          _isPast(_resolved(step, context), context.today),
    );
  }

  /// Ответ, от которого зависит ветка без срока от отказа, пришёл: последняя
  /// подача по любому документу шага `depends_on_step` — с ответом. Любая
  /// подача дела, без отсечки по дню плана: план после развилки (AG-0039)
  /// создаётся после ответа. Привязать не к чему (шага нет, документов
  /// из каталога нет) — ответа нет.
  static bool _replyArrived(
    PlanStep step, {
    required Plan plan,
    required Facts facts,
    required Catalog catalog,
  }) {
    final dependsOn = step.condition?.dependsOnStep;
    final source = plan.steps.where((other) => other.n == dependsOn);
    final ids = [
      for (final other in source)
        for (final id in other.documents)
          if (catalog[id] != null) id,
    ];

    return ids.any(
      (id) =>
          (PlanSubmissions.latest(facts.submissions, id)?.response ??
              SubmissionResponse.none) !=
          SubmissionResponse.none,
    );
  }

  /// Срок прошёл — для подписи раздела; ожидание и поданное не торопят.
  static DateTime? _overdueDate(
    PlanStep step,
    DateTime? pastDate, {
    required bool isSubmitted,
  }) => step.kind == StepKind.wait || isSubmitted ? null : pastDate;

  /// Вид бейджа срока (D74): даты нет — без бейджа; `wait` — ждём вторую
  /// сторону, остальное — срок самого взыскателя.
  static PlanDeadlineBadge badgeOf(StepKind kind, DateTime? dueDate) =>
      switch ((kind, dueDate)) {
        (_, null) => PlanDeadlineBadge.none,
        (StepKind.wait, _) => PlanDeadlineBadge.reply,
        _ => PlanDeadlineBadge.submit,
      };

  /// Сайты, у которых на S8 есть условие второй строкой — подписи клиента
  /// «(если алименты в ТДС)», «(если алименты в долях, а должник не
  /// работает)» (К-18, SPEC AG-0047 §7).
  static const Set<StepLink> linksWithCondition = {
    StepLink.alimonyIndexationCalc,
    StepLink.rosstatSalaries,
  };

  static PlanStepNoteKind _noteKind(String code) => switch (code) {
    'lawyer_required' => PlanStepNoteKind.lawyer,
    'state_fee' || 'admin_claim_state_fee' => PlanStepNoteKind.stateFee,
    _ => PlanStepNoteKind.other,
  };

  /// Справка клиента в шаге по id из банка (D82): инструкция плашкой или
  /// шитом, сайты шага с сайтом инструкции-плашки, плашки по кодам, PDF
  /// клиента по ссылке-файлу (D83) — не среди сайтов.
  static ({
    String? instruction,
    PlanHowToItem? howTo,
    List<StepLink> links,
    List<PlanStepNote> notes,
    String? guideId,
  })
  _help(PlanStep step, QuestionBank? bank, Facts facts) {
    final instruction = PlanBlocks.instructionOf(step, bank);
    final isSheet = instruction?.isSheet ?? false;

    return (
      instruction: isSheet ? null : instruction?.text,
      howTo: isSheet && instruction != null ? _howTo(instruction, facts) : null,
      guideId: step.links.map(PlanGuides.idOf).nonNulls.firstOrNull,
      links: <StepLink>{
        for (final link in step.links)
          if (link != StepLink.unknown && PlanGuides.idOf(link) == null) link,
        if (instruction != null && !isSheet)
          if (StepLink.fromId(instruction.link) case final link?
              when link != StepLink.unknown)
            link,
      }.toList(),
      notes: [
        for (final warning in step.warnings)
          if (!_appOnlyCodes.contains(warning.code))
            ?_note(warning, PlanBlocks.noteOf(warning.code, step, bank)),
      ],
    );
  }

  /// Плашка шага: код из банка — заголовок, текст и тон клиента; иначе —
  /// вид по коду и текст модели (D74, D82). Кода в банке нет (банк старый
  /// или не загрузился), а текст модели пустой (по [ФОРМАТ] у кодов банка
  /// он `""`) — плашки нет, пустую не рисуем (ревью AG-0047).
  static PlanStepNote? _note(PlanWarning warning, BlockNote? fixed) {
    if (fixed == null) {
      if (warning.text.trim().isEmpty) return null;

      return PlanStepNote(kind: _noteKind(warning.code), text: warning.text);
    }

    return PlanStepNote(
      kind: fixed.tone == BlockNoteTone.lawyer
          ? PlanStepNoteKind.lawyer
          : switch (_noteKind(warning.code)) {
              PlanStepNoteKind.stateFee => PlanStepNoteKind.stateFee,
              _ => PlanStepNoteKind.other,
            },
      title: fixed.title,
      text: fixed.text,
    );
  }

  static PlanHowToItem _howTo(BlockInstruction instruction, Facts facts) =>
      PlanHowToItem(
        title: instruction.title,
        subtitle: instruction.subtitle,
        steps: [
          for (final step in instruction.steps)
            PlanHowToStep(
              text: step.text,
              quote: switch (step.quote) {
                final quote? => PlanQuote.fill(quote, facts),
                null => null,
              },
            ),
        ],
        note: instruction.note,
        link: switch (StepLink.fromId(instruction.link)) {
          StepLink.unknown || null => null,
          final link => link,
        },
      );

  /// Смена статуса с S8 (D84): сейчас только на «Не возбуждено» и только
  /// у «Окончено» — то же правило проверяет валидатор; дело уже сменило
  /// статус (план устарел, D73) — действия нет.
  static EnforcementStatus? _statusSwitch(PlanStep step, Facts facts) =>
      step.switchStatus == EnforcementStatus.notOpened &&
          facts.enforcement?.status == EnforcementStatus.closed
      ? EnforcementStatus.notOpened
      : null;

  static PlanReplyTarget? _replyTarget(
    PlanStep step, {
    required Plan plan,
    required Facts facts,
    required Catalog catalog,
  }) {
    final dependsOn = step.condition?.dependsOnStep;
    if (dependsOn == null) return null;

    final source = plan.steps
        .where((other) => other.n == dependsOn)
        .firstOrNull;
    final item = source?.documents
        .map((id) => catalog[id])
        .nonNulls
        .firstOrNull;
    if (item == null) return null;

    final submission = PlanSubmissions.latestSince(
      facts.submissions,
      item.id,
      plan.createdAt,
    );

    return PlanReplyTarget(
      item: item,
      submission: submission?.id == null ? null : submission,
    );
  }

  static PlanDocumentItem _document(
    CatalogItem item,
    _Context context, {
    bool isOverdueOnly = false,
  }) => PlanDocumentItem(
    templateId: item.id,
    title: item.title,
    status: _status(
      item,
      context.plan,
      context.facts,
      isArchive: context.isArchive,
    ),
    isOverdueOnly: isOverdueOnly,
  );

  static PlanDocumentStatus _status(
    CatalogItem item,
    Plan plan,
    Facts facts, {
    required bool isArchive,
  }) {
    // Прежняя версия — без статусов: они про текущее дело (D72).
    if (isArchive) return PlanDocumentStatus.archived;
    if (!item.hasTemplate) return PlanDocumentStatus.noTemplate;
    if (_isSubmitted(item.id, plan, facts)) return PlanDocumentStatus.submitted;

    return (plan.missingFields[item.id]?.isNotEmpty ?? false)
        ? PlanDocumentStatus.missing
        : PlanDocumentStatus.ready;
  }

  static bool _isSubmitted(String templateId, Plan plan, Facts facts) =>
      PlanSubmissions.latestSince(
        facts.submissions,
        templateId,
        plan.createdAt,
      ) !=
      null;
}

/// Общее для всех шагов одного плана — то, что [PlanGrouping.build]
/// передаёт в разбор шага.
typedef _Context = ({
  Plan plan,
  Facts facts,
  Catalog catalog,
  DeadlineResolver resolver,
  DateTime today,
  bool isArchive,
  QuestionBank? bank,
  DeadlineAnchors anchors,
  RawFacts rawFacts,
});

/// Место шага в группе: номер на экране, подсказки о подаче над ним
/// и истёк ли в группе срок ожидания (D77).
typedef _Place = ({
  int number,
  List<PlanSubmitHint> submitHints,
  bool waitExpired,
});
