import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/case_data.dart';
import 'package:reference/reference.dart';

/// Фикстуры S8 по референсу AG-0015: формулировки — наши заглушки,
/// не правила клиента.
abstract final class PlanFixture {
  static const caseId = 'case-1';
  static const turnId = 'turn-1';
  static const caseTitle = 'Иванов И. И.';

  static final DateTime createdAt = DateTime.utc(2026, 9, 19, 10);

  /// «Сегодня» в тестах: до срока ответа 12 октября.
  static final DateTime today = DateTime(2026, 9, 25);

  static final Catalog catalog = Catalog(
    version: 'v1',
    items: const [
      CatalogItem(
        id: 'req_ip_status_info',
        title: 'Заявление о ходе производства',
        hasTemplate: true,
      ),
      CatalogItem(
        id: 'pet_property_financial_check',
        title: 'Выявление имущества и доходов',
        hasTemplate: true,
      ),
      CatalogItem(
        id: 'pet_arrest_accounts_property',
        title: 'Арест счетов и имущества',
        hasTemplate: true,
      ),
      CatalogItem(
        id: 'complaint_osp_head',
        title: 'Жалоба начальнику ОСП',
        hasTemplate: false,
      ),
      // Адресат — суд: подсказка К-3 (AG-0044).
      CatalogItem(
        id: 'claim_tds_form',
        title: 'Иск об изменении формы взыскания',
        hasTemplate: true,
        addressee: CatalogAddressee.court,
      ),
    ],
  );

  static const baseDocuments = [
    'req_ip_status_info',
    'pet_property_financial_check',
    'pet_arrest_accounts_property',
  ];

  static PlanStep step({
    required int n,
    String title = 'Шаг',
    String body = 'Что делать',
    StepKind kind = StepKind.action,
    PlanPhase phase = PlanPhase.now,
    List<String> documents = const [],
    StepCondition? condition,
    Deadline? deadline,
    String? blockId,
    String? goToBlock,
    List<PlanWarning> warnings = const [],
    String? checklistId,
    List<StepLink> links = const [],
    List<StepAlternative> alternatives = const [],
    String? howtoId,
    List<String> overdueDocuments = const [],
    EnforcementStatus? switchStatus,
    List<String> ask = const [],
    Deadline? notBefore,
  }) => PlanStep(
    n: n,
    kind: kind,
    phase: phase,
    title: title,
    body: body,
    documents: documents,
    condition: condition,
    deadline: deadline,
    blockId: blockId,
    goToBlock: goToBlock,
    warnings: warnings,
    checklistId: checklistId,
    links: links,
    alternatives: alternatives,
    howtoId: howtoId,
    overdueDocuments: overdueDocuments,
    switchStatus: switchStatus,
    ask: ask,
    notBefore: notBefore,
  );

  /// «Окончено», лист потеряли приставы (мок `closed_lost`): шаг 3 без
  /// документа со сменой статуса на «Не возбуждено» (AG-0048, D84).
  static Plan closedLost() => withDocuments(
    steps: [
      step(n: 1, title: 'Запросите справку об утере листа'),
      step(n: 2, title: 'Получите дубликат листа в суде'),
      step(
        n: 3,
        title: 'Подайте заявление о возбуждении производства по дубликату',
        switchStatus: EnforcementStatus.notOpened,
        condition: const StepCondition(text: 'Если', dependsOnStep: 1),
      ),
    ],
  );

  /// Факты дела «Окончено».
  static const Facts closedFacts = Facts(
    enforcement: Enforcement(status: EnforcementStatus.closed),
  );

  /// S8: база с документами, предупреждение, допущение, «сейчас» и «если».
  static Plan withDocuments({
    PlanAlgorithm algorithm = PlanAlgorithm.base,
    List<PlanStep>? steps,
  }) => Plan(
    id: 'plan-1',
    caseId: caseId,
    turnId: turnId,
    version: 1,
    createdAt: createdAt,
    algorithm: algorithm,
    summary:
        'Пристав не совершает исполнительных действий. Подаём базовый '
        'комплекс ходатайств сразу, одним визитом.',
    missingFields: const {
      'pet_arrest_accounts_property': ['creditor.bank_account'],
    },
    warnings: const [
      PlanWarning(
        code: 'coap',
        text:
            'Заявление по ст. 5.35.1 КоАП обязательно — долг больше двух '
            'месяцев.',
      ),
    ],
    assumptions: const ['Исходим из того, что должник не работает официально.'],
    steps:
        steps ??
        [
          step(
            n: 1,
            kind: StepKind.document,
            title: 'Подайте базовые ходатайства — все сразу',
            body: '3 документа · одним визитом · штамп на каждом',
            documents: baseDocuments,
            deadline: const Deadline(
              kind: DeadlineKind.workingDays,
              value: 16,
              from: DeadlineFrom.delivery,
            ),
          ),
          step(
            n: 2,
            title: 'Проверьте должника в сервисе «Розыск» ФССП',
            body: 'Раз в неделю · 5 минут',
          ),
          step(
            n: 3,
            kind: StepKind.document,
            phase: PlanPhase.conditional,
            title: 'жалоба начальнику ОСП',
            documents: const ['complaint_osp_head'],
            condition: const StepCondition(
              text: 'Пришла отписка или срок истёк',
              dependsOnStep: 1,
            ),
          ),
        ],
    documents: [
      for (final id in [...baseDocuments, 'complaint_osp_head'])
        PlanDocument(templateId: id, required: true),
    ],
  );

  /// План со спецблоком «5.35.1 КоАП» (AG-0039, П8): шаг 1 с документами
  /// и ветка 3 с «Пришёл ответ» по документу шага 1 — шаги блока
  /// [blockId]; шаг 2 — базовый.
  static Plan withBlockReply({String? blockId = 'koap_5_35_1'}) {
    final base = withDocuments();

    return withDocuments(
      steps: [
        for (final step in base.steps)
          if (step.n == 2)
            step
          else
            PlanFixture.step(
              n: step.n,
              kind: step.kind,
              phase: step.phase,
              title: step.title,
              body: step.body,
              documents: step.documents,
              condition: step.condition,
              deadline: step.deadline,
              blockId: blockId,
            ),
      ],
    );
  }

  /// Банк со спецблоками (D74): порядок клиента — Розыск, 5.35.1, 157 УК,
  /// Неустойка. Тексты — заглушки.
  static final QuestionBank blockBank = QuestionBank(
    version: 'v2',
    questions: const [],
    blocks: [
      QuestionBlock(
        id: 'search',
        title: 'Розыск',
        hint: 'Объявить розыск',
        order: 1,
        closedReasons: const [
          BlockClosedReason(code: 'not_hiding', text: 'Розыск не требуется.'),
        ],
      ),
      QuestionBlock(
        id: 'koap_5_35_1',
        title: '5.35.1 КоАП',
        hint: 'Привлечь должника',
        order: 2,
        closedReasons: const [
          BlockClosedReason(
            code: 'no_grounds',
            text: 'Нет оснований — нужно 3 месяца неуплаты',
          ),
        ],
      ),
      QuestionBlock(
        id: 'uk_157',
        title: '157 УК',
        hint: 'Уголовная ответственность',
        order: 3,
      ),
      QuestionBlock(
        id: 'penalty',
        title: 'Неустойка',
        hint: 'Взыскать неустойку',
        order: 4,
        checklists: [
          BlockChecklist(
            id: 'penalty_docs',
            items: const ['Расчёт неустойки', 'Копия решения суда'],
          ),
        ],
      ),
    ],
  );

  /// Банк с текстами клиента по id (D82): инструкции «Ареста» — плашка
  /// и шит с цитатой, плашки «Расчёта» и адм. иска. Тексты — из v4.
  static final QuestionBank helpBank = QuestionBank(
    version: 'v4',
    questions: const [],
    blocks: [
      QuestionBlock(
        id: 'arrest_sale',
        title: 'Арест и реализация',
        hint: 'Арест авто или недвижимости',
        order: 1,
        instructions: [
          BlockInstruction(
            id: 'lot_search',
            title: 'Как найти лот',
            text: 'Зайдите на сайт ТУ Росимущества  своего региона.',
            link: 'rosim_regional',
          ),
          BlockInstruction(
            id: 'rosim_request',
            title: 'Как подать обращение в ТУ Росимущества',
            subtitle: 'В ТУ Росимущества вашего региона',
            steps: const [
              BlockInstructionStep(text: 'Откройте сайт.'),
              BlockInstructionStep(
                text: 'Вставьте:',
                quote:
                    'Прошу сообщить ({{debtor.full_name|ФИО}}), '
                    '({{enforcement.osp.name|ОСП}})',
              ),
            ],
            note: 'Ответ — на почту',
            link: 'rosim_regional',
          ),
        ],
      ),
      QuestionBlock(
        id: 'debt_calc',
        title: 'Расчёт задолженности',
        hint: 'Проверить расчёт',
        order: 2,
        notes: const [
          BlockNote(
            code: 'calc_complex',
            tone: BlockNoteTone.lawyer,
            title: 'Математика сложная?',
            text: 'Обратитесь к юристу.',
          ),
        ],
      ),
      QuestionBlock(
        id: 'admin_claim',
        title: 'Административный иск',
        hint: 'Обжаловать в суде',
        order: 3,
        notes: const [
          BlockNote(
            code: 'admin_claim_state_fee',
            tone: BlockNoteTone.neutral,
            text: 'Госпошлина 3 000 рублей.',
          ),
          BlockNote(
            code: 'admin_claim_lawyer',
            tone: BlockNoteTone.lawyer,
            text: 'Рекомендуем вести дело с юристом.',
          ),
        ],
      ),
    ],
  );

  /// Каталог адм. иска (D83): каталог S8 и документы блока — иск,
  /// ходатайство о восстановлении срока (с шаблоном — для «Скачать все»),
  /// судебный контроль.
  static final Catalog adminClaimCatalog = Catalog(
    version: 'v1',
    items: [
      ...catalog.items,
      const CatalogItem(
        id: 'claim_admin_mock',
        title: 'Административное исковое заявление',
        hasTemplate: true,
        addressee: CatalogAddressee.court,
      ),
      const CatalogItem(
        id: 'pet_restore_deadline_mock',
        title: 'Ходатайство о восстановлении срока',
        hasTemplate: true,
        addressee: CatalogAddressee.court,
      ),
      const CatalogItem(
        id: 'claim_court_control_mock',
        title: 'Заявление о судебном контроле',
        hasTemplate: false,
        addressee: CatalogAddressee.court,
      ),
    ],
  );

  /// Банк с предупреждением блока адм. иска (D83) — текст v4.
  static final QuestionBank adminClaimBank = QuestionBank(
    version: 'v4',
    questions: const [],
    blocks: [
      QuestionBlock(
        id: 'admin_claim',
        title: 'Административный иск',
        hint: 'Обжаловать в суде',
        order: 1,
        notes: const [
          BlockNote(
            code: 'admin_claim_state_fee',
            tone: BlockNoteTone.neutral,
            text: 'Госпошлина 3 000 рублей.',
          ),
          BlockNote(
            code: 'pretrial_not_passed',
            tone: BlockNoteTone.neutral,
            title: 'Досудебный этап не пройден',
            text: 'Сейчас суд может вернуть иск.',
          ),
        ],
      ),
    ],
  );

  /// Срок иска — 10 рабочих дней от последнего ответа пристава (D83).
  static const Deadline lastReplyDeadline = Deadline(
    kind: DeadlineKind.workingDays,
    value: 10,
    from: DeadlineFrom.lastReply,
  );

  /// «Административный иск» (SPEC AG-0047 §6): основные — база и жалоба
  /// (шаг 2), раздел — госпошлина, иск со сроком от ответа, ходатайством
  /// на прошедший срок и PDF, судебный контроль. Предупреждение блока —
  /// `pretrial_not_passed`.
  static Plan withAdminClaim({
    bool withComplaint = true,
    Deadline? claimDeadline = lastReplyDeadline,
    List<PlanWarning> blockWarnings = const [
      PlanWarning(code: 'pretrial_not_passed', text: ''),
    ],
  }) => Plan(
    id: 'plan-admin',
    caseId: caseId,
    turnId: turnId,
    version: 1,
    createdAt: createdAt,
    algorithm: PlanAlgorithm.base,
    summary: 'Иск в суд.',
    // Ходатайство — тоже в документах плана (D83), показ — по сроку.
    documents: [
      for (final id in [
        ...baseDocuments,
        'complaint_osp_head',
        'claim_admin_mock',
        'pet_restore_deadline_mock',
        'claim_court_control_mock',
      ])
        PlanDocument(templateId: id, required: true),
    ],
    blocks: [
      PlanBlock(
        blockId: 'admin_claim',
        state: BlockState.inPlan,
        warnings: blockWarnings,
      ),
    ],
    steps: [
      step(n: 1, kind: StepKind.document, documents: baseDocuments),
      if (withComplaint)
        step(
          n: 2,
          kind: StepKind.document,
          title: 'Подайте жалобу начальнику ОСП',
          documents: const ['complaint_osp_head'],
        ),
      step(
        n: 3,
        title: 'Оплатите госпошлину',
        blockId: 'admin_claim',
        warnings: const [PlanWarning(code: 'admin_claim_state_fee', text: '')],
      ),
      step(
        n: 4,
        kind: StepKind.document,
        title: 'Подайте административный иск',
        blockId: 'admin_claim',
        documents: const ['claim_admin_mock'],
        overdueDocuments: const ['pet_restore_deadline_mock'],
        deadline: claimDeadline,
        links: const [StepLink.adminClaimGuide],
      ),
      step(
        n: 5,
        kind: StepKind.document,
        title: 'Подайте заявление о судебном контроле',
        blockId: 'admin_claim',
        documents: const ['claim_court_control_mock'],
        condition: const StepCondition(
          text: 'Если пристав не исполняет решение суда',
        ),
      ),
    ],
  );

  /// Шаги со справкой клиента (D82): торги — плашка-инструкция, запрос
  /// в ТУ — кнопка и шит, расчёт — ссылки с условием и «Математика
  /// сложная?», иск — плашки банка.
  static Plan withStepHelp() => Plan(
    id: 'plan-help',
    caseId: caseId,
    turnId: turnId,
    version: 1,
    createdAt: createdAt,
    algorithm: PlanAlgorithm.base,
    summary: 'Справка в шагах.',
    steps: [
      step(
        n: 1,
        kind: StepKind.check,
        title: 'Проверьте имущество на торгах',
        body: 'Без документов',
        blockId: 'arrest_sale',
        howtoId: 'lot_search',
        links: const [StepLink.torgiGovLots],
      ),
      step(
        n: 2,
        title: 'Запрос в ТУ Росимущества',
        body: '',
        blockId: 'arrest_sale',
        howtoId: 'rosim_request',
      ),
      step(
        n: 3,
        kind: StepKind.check,
        title: 'Проверьте расчёт пристава самостоятельно',
        body: 'Прежде чем жаловаться, проверьте.',
        blockId: 'debt_calc',
        links: const [StepLink.alimonyIndexationCalc, StepLink.rosstatSalaries],
        warnings: const [PlanWarning(code: 'calc_complex', text: '')],
      ),
      step(
        n: 4,
        title: 'Оплатите госпошлину',
        body: '',
        blockId: 'admin_claim',
        warnings: const [
          PlanWarning(code: 'admin_claim_state_fee', text: ''),
          PlanWarning(code: 'admin_claim_lawyer', text: 'текст модели'),
        ],
      ),
    ],
  );

  /// Шаги спецблока изнутри (D74, AG-0038): шаг 1 — срок взыскателя от
  /// вручения (вручено 18.09 → 12.10), шаг 2 — плашки, чек-лист чужого
  /// блока, сайты с `unknown`, выбор «или» с документом вне каталога.
  static Plan withStepDetails() => Plan(
    id: 'plan-4',
    caseId: caseId,
    turnId: turnId,
    version: 4,
    createdAt: createdAt,
    algorithm: PlanAlgorithm.base,
    summary: 'Шаги спецблока.',
    steps: [
      step(
        n: 1,
        kind: StepKind.document,
        title: 'Обжалуйте отказ в районном суде',
        body: 'Срок в сутках — выходные считаются',
        blockId: 'koap_5_35_1',
        deadline: const Deadline(
          kind: DeadlineKind.workingDays,
          value: 16,
          from: DeadlineFrom.delivery,
          submissionTemplateId: 'req_ip_status_info',
        ),
      ),
      step(
        n: 2,
        kind: StepKind.document,
        title: 'Выберите, как оспорить расчёт',
        body: 'Один из двух путей',
        blockId: 'search',
        warnings: const [
          PlanWarning(code: 'lawyer_required', text: 'Оба пути — через суд.'),
          PlanWarning(code: 'state_fee', text: 'Госпошлина — 3 000 ₽.'),
          PlanWarning(code: 'limitation', text: 'Срок давности — 3 года.'),
        ],
        checklistId: 'penalty_docs',
        links: const [StepLink.penaltyCalc, StepLink.unknown],
        alternatives: const [
          StepAlternative(
            title: 'Административный иск',
            body: 'Оспаривает постановление пристава',
            documents: ['req_ip_status_info', 'not_in_catalog'],
          ),
          StepAlternative(
            title: 'Иск в твёрдой сумме',
            body: 'Суд сам определит размер долга',
          ),
        ],
      ),
    ],
  );

  /// Разделы блоков и подсказки о подаче (AG-0044): основные шаги — база
  /// (ОСП), госпошлина без документов, иск (суд); «Розыск» — заявление
  /// с «ПОДАТЬ ДО» и ожидание; «5.35.1 КоАП» — только ожидание.
  static Plan withSections() {
    const delivery = Deadline(
      kind: DeadlineKind.workingDays,
      value: 16,
      from: DeadlineFrom.delivery,
      submissionTemplateId: 'req_ip_status_info',
    );

    return withDocuments(
      steps: [
        step(
          n: 1,
          kind: StepKind.document,
          title: 'Подайте базовые ходатайства',
          body: 'Одним визитом · штамп на каждом',
          documents: const ['req_ip_status_info'],
        ),
        step(
          n: 2,
          title: 'Оплатите госпошлину',
          body: 'Квитанцию приложите к иску',
        ),
        step(
          n: 3,
          kind: StepKind.document,
          title: 'Подайте иск в районный суд',
          documents: const ['claim_tds_form'],
        ),
        step(
          n: 4,
          kind: StepKind.document,
          title: 'Подайте заявление о розыске',
          documents: const ['pet_property_financial_check'],
          deadline: delivery,
          blockId: 'search',
        ),
        step(
          n: 5,
          kind: StepKind.wait,
          title: 'Дождитесь постановления о розыске',
          deadline: delivery,
          blockId: 'search',
        ),
        step(
          n: 6,
          kind: StepKind.wait,
          title: 'Дождитесь протокола',
          deadline: delivery,
          blockId: 'koap_5_35_1',
        ),
      ],
    );
  }

  /// «Действий не требуется» (D74): `no_action` без шагов.
  static Plan noAction({List<PlanStep> steps = const []}) => Plan(
    id: 'plan-5',
    caseId: caseId,
    turnId: turnId,
    version: 5,
    createdAt: createdAt,
    algorithm: PlanAlgorithm.noAction,
    summary:
        'Производство окончено: долг погашен полностью. Подавать ничего '
        'не нужно.',
    steps: steps,
  );

  /// План со спецблоками: шаги 2–3 — «Розыск», шаг 4 ведёт в «157 УК»,
  /// «5.35.1» закрыт, блок вне банка — `ghost`. [mainGoToBlock] — переход
  /// из основного шага 1 (блок в плане — к его разделу).
  static Plan withBlocks({String? mainGoToBlock}) => Plan(
    id: 'plan-3',
    caseId: caseId,
    turnId: turnId,
    version: 3,
    createdAt: createdAt,
    algorithm: PlanAlgorithm.base,
    summary: 'План со спецблоками.',
    steps: [
      step(n: 1, title: 'Базовые ходатайства', goToBlock: mainGoToBlock),
      step(n: 3, title: 'Проверьте розыск', blockId: 'search'),
      step(n: 2, title: 'Заявление о розыске', blockId: 'search'),
      step(
        n: 4,
        title: 'Можно заявлять по 157 УК',
        blockId: 'koap_5_35_1',
        goToBlock: 'uk_157',
      ),
      step(n: 5, title: 'Шаг блока вне банка', blockId: 'ghost'),
    ],
    blocks: const [
      PlanBlock(blockId: 'search', state: BlockState.inPlan),
      PlanBlock(
        blockId: 'koap_5_35_1',
        state: BlockState.closed,
        reasonCode: 'no_grounds',
      ),
      PlanBlock(blockId: 'uk_157', state: BlockState.closed),
      PlanBlock(blockId: 'ghost', state: BlockState.inPlan),
    ],
  );

  /// Факты со статусом производства [status] — список блоков только при
  /// «Возбуждено».
  static Facts factsWith(EnforcementStatus? status) =>
      Facts(enforcement: Enforcement(status: status));

  /// «Возбуждено» и подача базового запроса, врученная 18 сентября, —
  /// от неё считаются сроки [withSections] (12 октября).
  static Facts factsWithDelivery() => Facts(
    enforcement: const Enforcement(status: EnforcementStatus.active),
    submissions: caseEntity().facts.submissions,
  );

  /// S8-wait: документов нет, шаг ожидания ссылается на подачу.
  static Plan waiting() => Plan(
    id: 'plan-2',
    caseId: caseId,
    turnId: turnId,
    version: 2,
    createdAt: createdAt,
    algorithm: PlanAlgorithm.base,
    summary:
        'Базовый комплекс подан 18 сентября. Пока идёт срок ответа, новые '
        'ходатайства подавать рано — они не ускорят пристава.',
    steps: [
      step(
        n: 1,
        kind: StepKind.wait,
        title: 'Дождитесь ответа пристава',
        body: 'Ответ приходит почтой или в ОСП',
        deadline: const Deadline(
          kind: DeadlineKind.workingDays,
          value: 16,
          from: DeadlineFrom.delivery,
          submissionTemplateId: 'req_ip_status_info',
        ),
      ),
      step(
        n: 2,
        title: 'Проверьте должника в сервисе «Розыск» ФССП',
        body: 'Раз в неделю · без документов · 5 минут',
      ),
      step(
        n: 3,
        kind: StepKind.document,
        phase: PlanPhase.conditional,
        title: 'жалоба начальнику ОСП',
        documents: const ['complaint_osp_head'],
        condition: const StepCondition(text: 'Пришла отписка или срок истёк'),
      ),
    ],
  );

  /// Дело: подача базового запроса вручена 18 сентября 2026.
  static Case caseEntity({
    List<Submission>? submissions,
    PlanStatus planStatus = PlanStatus.actual,
  }) => Case(
    id: caseId,
    title: caseTitle,
    status: CaseStatus.active,
    planStatus: planStatus,
    createdAt: DateTime.utc(2026, 9),
    updatedAt: createdAt,
    facts: Facts(
      submissions:
          submissions ??
          [
            Submission(
              templateId: 'req_ip_status_info',
              submittedAt: DateTime(2026, 9, 18),
              channel: SubmissionChannel.inPerson,
              deliveredAt: DateTime(2026, 9, 18),
            ),
          ],
    ),
  );

  static Turn turn({
    TurnStatus status = TurnStatus.ready,
    TurnResult? result,
  }) => Turn(
    id: turnId,
    caseId: caseId,
    status: status,
    input: const MessageTurnInput('Пристав бездействует'),
    createdAt: createdAt,
    completedAt: DateTime.utc(2026, 9, 19, 10, 0, 9),
    result: result,
  );
}
