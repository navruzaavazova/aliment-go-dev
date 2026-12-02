import 'package:alimony_core/alimony_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plan/domain/entities/download_bundle.dart';
import 'package:plan/domain/entities/plan_block_section.dart';
import 'package:plan/domain/entities/plan_screen_data.dart';
import 'package:plan/domain/plan_grouping.dart';
import 'package:reference/reference.dart';

import '../support/plan_fixture.dart';

/// Разделы спецблоков и подсказки о подаче на S8 (AG-0044, SPEC §2–3).
void main() {
  final resolver = DeadlineResolver(WorkingDayCalendar.ru());
  final writReceivedAt = DateTime(2026, 9);

  /// Срок от получения листа — 1 сентября; «сегодня» — 25 сентября.
  Deadline days(int value) => Deadline(
    kind: DeadlineKind.calendarDays,
    value: value,
    from: DeadlineFrom.writReceived,
  );
  // 11 сентября — прошёл; 1 и 11 октября — впереди.
  final past = days(10);
  final soon = days(30);
  final later = days(40);

  final catalog = Catalog(
    version: 'v1',
    items: const [
      CatalogItem(
        id: 'pet_osp',
        title: 'Ходатайство',
        hasTemplate: true,
        addressee: CatalogAddressee.osp,
      ),
      CatalogItem(
        id: 'complaint_ufssp',
        title: 'Жалоба в УФССП',
        hasTemplate: true,
        addressee: CatalogAddressee.ufssp,
      ),
      CatalogItem(
        id: 'pet_unknown',
        title: 'Документ с незнакомым адресатом',
        hasTemplate: true,
        addressee: CatalogAddressee.unknown,
      ),
      CatalogItem(
        id: 'pet_old_cache',
        title: 'Документ из старого кэша',
        hasTemplate: true,
      ),
      CatalogItem(
        id: 'claim_court',
        title: 'Иск',
        hasTemplate: true,
        addressee: CatalogAddressee.court,
      ),
      CatalogItem(
        id: 'claim_court_2',
        title: 'Второй иск',
        hasTemplate: true,
        addressee: CatalogAddressee.court,
      ),
    ],
  );

  Plan plan(List<PlanStep> steps) => Plan(
    id: 'plan-s',
    caseId: PlanFixture.caseId,
    turnId: PlanFixture.turnId,
    version: 7,
    createdAt: PlanFixture.createdAt,
    algorithm: PlanAlgorithm.base,
    summary: 'Разделы',
    steps: steps,
    documents: [
      for (final step in steps)
        for (final id in [
          ...step.documents,
          for (final alternative in step.alternatives) ...alternative.documents,
        ])
          PlanDocument(templateId: id, required: true),
    ],
  );

  // Срок от получения листа считается только при `writ_sent: true`
  // (DeadlineResolver, ревью AG-0055) — дата листа здесь лишь опора сроков.
  Facts facts({List<Submission> submissions = const []}) => Facts(
    enforcement: Enforcement(
      status: EnforcementStatus.active,
      writSent: true,
      writReceivedAt: writReceivedAt,
    ),
    submissions: submissions,
  );

  /// Подача этого плана — документ поданным считается с дня плана.
  Submission submitted(String templateId) => Submission(
    templateId: templateId,
    submittedAt: DateTime(2026, 9, 20),
    channel: SubmissionChannel.inPerson,
  );

  PlanScreenData build(
    List<PlanStep> steps, {
    List<Submission> submissions = const [],
    PlanVersionArchive? archive,
    QuestionBank? bank,
  }) => PlanGrouping.build(
    plan: plan(steps),
    caseTitle: PlanFixture.caseTitle,
    facts: facts(submissions: submissions),
    catalog: catalog,
    resolver: resolver,
    today: PlanFixture.today,
    archive: archive,
    bank: bank ?? PlanFixture.blockBank,
  );

  DateTime dateOf(Deadline deadline) => resolver.resolve(deadline, facts())!;

  PlanStep step(
    int n, {
    String? blockId,
    StepKind kind = StepKind.document,
    List<String> documents = const [],
    Deadline? deadline,
    List<StepAlternative> alternatives = const [],
  }) => PlanFixture.step(
    n: n,
    title: 'Шаг $n',
    kind: kind,
    blockId: blockId,
    documents: documents,
    deadline: deadline,
    alternatives: alternatives,
  );

  group('разбивка на основные шаги и разделы', () {
    final data = build([
      step(1),
      step(5, blockId: 'koap_5_35_1'),
      step(2, blockId: 'search'),
      step(3),
      step(4, blockId: 'search'),
      step(6, blockId: 'ghost'),
    ]);

    test('без блока и с блоком не из банка — основные, 1…N подряд', () {
      expect(data.mainSteps.map((s) => (s.number, s.planNumber)), [
        (1, 1),
        (2, 3),
        (3, 6),
      ]);
    });

    test('разделы — по первому шагу блока, нумерация своя', () {
      expect(data.sections.map((s) => s.blockId), ['search', 'koap_5_35_1']);
      expect(data.sections.first.title, 'Розыск');
      expect(data.sections.first.steps.map((s) => (s.number, s.planNumber)), [
        (1, 2),
        (2, 4),
      ]);
      expect(data.sections.last.steps.single.number, 1);
      expect(data.sections.first.stepCount, 2);
    });

    test('allSteps — основные, затем разделы; число шагов — все шаги', () {
      expect(data.allSteps.map((s) => s.planNumber), [1, 3, 6, 2, 4, 5]);
      expect(data.stepCount, 6);
    });

    test('банка нет — все шаги основные', () {
      final noBank = PlanGrouping.build(
        plan: plan([step(1), step(2, blockId: 'search')]),
        caseTitle: PlanFixture.caseTitle,
        facts: facts(),
        catalog: catalog,
        resolver: resolver,
        today: PlanFixture.today,
      );

      expect(noBank.sections, isEmpty);
      expect(noBank.mainSteps.map((s) => s.number), [1, 2]);
    });
  });

  group('подпись шапки раздела — первая подходящая', () {
    PlanBlockSection section(
      List<PlanStep> steps, {
      List<Submission> submissions = const [],
      PlanVersionArchive? archive,
    }) => build(
      steps,
      submissions: submissions,
      archive: archive,
    ).sections.single;

    test('срок подачи прошёл — самый ранний, важнее остальных', () {
      final result = section([
        step(1, blockId: 'search', documents: ['pet_osp'], deadline: past),
        step(2, blockId: 'search', documents: ['pet_osp'], deadline: soon),
        step(3, blockId: 'search', kind: StepKind.wait, deadline: later),
      ]);

      expect(
        result.caption,
        PlanSectionCaption(PlanSectionCaptionKind.overdue, dateOf(past)),
      );
      expect(result.expandedByDefault, isTrue);
      // У шага — как у непосчитанного срока (⏳ Q42): даты и бейджа нет.
      expect(result.steps.first.dueDate, isNull);
      expect(result.steps.first.overdueDate, dateOf(past));
    });

    test('прошедший срок у ожидания и у поданного — не «прошёл»', () {
      final result = section(
        [
          step(1, blockId: 'search', kind: StepKind.wait, deadline: past),
          step(2, blockId: 'search', documents: ['pet_osp'], deadline: past),
        ],
        submissions: [submitted('pet_osp')],
      );

      expect(result.steps.map((s) => s.overdueDate), [null, null]);
      expect(result.caption.kind, isNot(PlanSectionCaptionKind.overdue));
    });

    test('«ПОДАТЬ ДО» — ближайший, важнее «ОТВЕТ ДО»', () {
      final result = section([
        step(1, blockId: 'search', kind: StepKind.wait, deadline: soon),
        step(2, blockId: 'search', documents: ['pet_osp'], deadline: later),
        step(3, blockId: 'search', deadline: soon),
      ]);

      expect(
        result.caption,
        PlanSectionCaption(PlanSectionCaptionKind.submitBy, dateOf(soon)),
      );
      expect(result.expandedByDefault, isTrue);
    });

    test('только ожидание — «ОТВЕТ ДО», раздел свёрнут', () {
      final result = section([
        step(1, blockId: 'search', kind: StepKind.wait, deadline: later),
        step(2, blockId: 'search', kind: StepKind.wait, deadline: soon),
      ]);

      expect(
        result.caption,
        PlanSectionCaption(PlanSectionCaptionKind.replyBy, dateOf(soon)),
      );
      expect(result.expandedByDefault, isFalse);
    });

    test('все шаги с документами поданы — «выполнены», свёрнут', () {
      final result = section(
        [
          step(1, blockId: 'search', documents: ['pet_osp']),
          step(2, blockId: 'search', documents: ['claim_court']),
          // Шаг без документов не в счёт.
          step(3, blockId: 'search'),
        ],
        submissions: [submitted('pet_osp'), submitted('claim_court')],
      );

      expect(result.caption.kind, PlanSectionCaptionKind.done);
      expect(result.expandedByDefault, isFalse);
    });

    test('подано не всё — не «выполнены», раскрыт', () {
      final result = section(
        [
          step(1, blockId: 'search', documents: ['pet_osp']),
          step(2, blockId: 'search', documents: ['claim_court']),
        ],
        submissions: [submitted('pet_osp')],
      );

      expect(result.caption.kind, PlanSectionCaptionKind.count);
      expect(result.expandedByDefault, isTrue);
    });

    test('без сроков и документов — число шагов, свёрнут', () {
      final result = section([
        step(1, blockId: 'search'),
        step(2, blockId: 'search'),
      ]);

      expect(
        result.caption,
        const PlanSectionCaption(PlanSectionCaptionKind.count),
      );
      expect(result.expandedByDefault, isFalse);
    });

    test('архив — число шагов, раскрыт', () {
      final steps = [
        step(1, blockId: 'search', documents: ['pet_osp'], deadline: past),
        step(2, blockId: 'search', kind: StepKind.wait, deadline: soon),
      ];
      final result = section(
        steps,
        archive: const PlanVersionArchive(version: 1),
      );

      expect(
        result.caption,
        const PlanSectionCaption(PlanSectionCaptionKind.count),
      );
      expect(result.expandedByDefault, isTrue);
      expect(result.steps.first.overdueDate, isNull);
    });
  });

  group('ветки и ожидание в разделе (D77, ревью)', () {
    /// Подача этого плана по `pet_osp`: вручена 21.09; [response] — ответ
    /// 24.09 или нет.
    Submission application({
      SubmissionResponse response = SubmissionResponse.none,
    }) => Submission(
      templateId: 'pet_osp',
      submittedAt: DateTime(2026, 9, 20),
      channel: SubmissionChannel.post,
      deliveredAt: DateTime(2026, 9, 21),
      response: response,
      responseAt: response == SubmissionResponse.none
          ? null
          : DateTime(2026, 9, 24),
    );

    // Ответ пристава — 16 рабочих дней от вручения (впереди).
    const replyWindow = Deadline(
      kind: DeadlineKind.workingDays,
      value: 16,
      from: DeadlineFrom.delivery,
      submissionTemplateId: 'pet_osp',
    );
    // Обжалование — 10 суток от отказа (04.10, впереди).
    const afterRefusal = Deadline(
      kind: DeadlineKind.calendarDays,
      value: 10,
      from: DeadlineFrom.refusal,
      submissionTemplateId: 'pet_osp',
    );
    const ifRefused = StepCondition(text: 'Если отказ', dependsOnStep: 1);

    PlanStep branch(
      int n, {
      required String blockId,
      List<String> documents = const [],
      Deadline? deadline,
      StepCondition condition = ifRefused,
    }) => PlanFixture.step(
      n: n,
      title: 'Ветка $n',
      kind: StepKind.document,
      blockId: blockId,
      documents: documents,
      deadline: deadline,
      condition: condition,
    );

    test('как blk-uk157: подано, ждём без срока — свёрнут, не «выполнено»', () {
      final result = build(
        [
          step(1, blockId: 'uk_157', documents: ['pet_osp']),
          step(2, blockId: 'uk_157', kind: StepKind.wait),
          branch(3, blockId: 'uk_157'),
          branch(4, blockId: 'uk_157'),
        ],
        submissions: [application()],
      ).sections.single;

      expect(
        result.caption,
        const PlanSectionCaption(PlanSectionCaptionKind.count),
      );
      expect(result.expandedByDefault, isFalse);
      expect(result.steps.map((s) => s.isPendingBranch), [
        false,
        false,
        true,
        true,
      ]);
    });

    test('ожидание со сроком — «ответ до», а не «выполнено»', () {
      final result = build(
        [
          step(1, blockId: 'uk_157', documents: ['pet_osp']),
          step(
            2,
            blockId: 'uk_157',
            kind: StepKind.wait,
            deadline: replyWindow,
          ),
        ],
        submissions: [application()],
      ).sections.single;

      expect(result.caption.kind, PlanSectionCaptionKind.replyBy);
      expect(result.expandedByDefault, isFalse);
    });

    List<PlanStep> koap() => [
      step(1, blockId: 'koap_5_35_1', documents: ['pet_osp']),
      step(
        2,
        blockId: 'koap_5_35_1',
        kind: StepKind.wait,
        deadline: replyWindow,
      ),
      branch(
        3,
        blockId: 'koap_5_35_1',
        documents: ['claim_court'],
        deadline: afterRefusal,
      ),
      branch(4, blockId: 'koap_5_35_1', deadline: afterRefusal),
    ];

    test('как blk-koap: жалоба на отказ до отказа — свёрнут, «ответ до»', () {
      final submissions = [application()];
      final result = build(koap(), submissions: submissions).sections.single;

      expect(
        result.caption,
        PlanSectionCaption(
          PlanSectionCaptionKind.replyBy,
          resolver.resolve(replyWindow, facts(submissions: submissions)),
        ),
      );
      expect(result.expandedByDefault, isFalse);
      expect(result.steps[2].isPendingBranch, isTrue);
    });

    test(
      'как blk-koap: пришёл отказ, срок посчитан — раскрыт, «подать до»',
      () {
        final refused = application(response: SubmissionResponse.refusal);
        final result = build(koap(), submissions: [refused]).sections.single;

        expect(
          result.caption,
          PlanSectionCaption(
            PlanSectionCaptionKind.submitBy,
            DateTime(2026, 10, 4),
          ),
        );
        expect(result.expandedByDefault, isTrue);
        expect(result.steps[2].isPendingBranch, isFalse);
      },
    );

    test('как blk-arrest: ветки не наступили — свёрнут, не «выполнено»', () {
      // «Оспорьте оценку» и «Согласие» — срок от вручения без подачи;
      // у второй нет шага, от которого она зависит.
      const delivery = Deadline(
        kind: DeadlineKind.workingDays,
        value: 10,
        from: DeadlineFrom.delivery,
      );
      final result = build(
        [
          step(1, blockId: 'search', documents: ['pet_osp', 'complaint_ufssp']),
          branch(
            2,
            blockId: 'search',
            documents: ['pet_unknown'],
            deadline: delivery,
          ),
          branch(
            3,
            blockId: 'search',
            documents: ['pet_old_cache'],
            deadline: delivery,
            condition: const StepCondition(text: 'Если торги не состоялись'),
          ),
        ],
        submissions: [application(), submitted('complaint_ufssp')],
      ).sections.single;

      expect(
        result.caption,
        const PlanSectionCaption(PlanSectionCaptionKind.count),
      );
      expect(result.expandedByDefault, isFalse);
      expect(result.steps.skip(1).map((s) => s.isPendingBranch), [true, true]);
    });

    group('ветка со сроком от вручения заявления', () {
      // Срок ветки — от вручения заявления (23.09, прошёл), а не от ответа:
      // вручение случается всегда, ветка может не понадобиться — наступает
      // по ответу, как ветка без срока (ревью итерации 3).
      const fromDelivery = Deadline(
        kind: DeadlineKind.workingDays,
        value: 2,
        from: DeadlineFrom.delivery,
        submissionTemplateId: 'pet_osp',
      );
      List<PlanStep> steps() => [
        step(1, blockId: 'search', documents: ['pet_osp']),
        branch(
          2,
          blockId: 'search',
          documents: ['claim_court'],
          deadline: fromDelivery,
        ),
      ];

      test('до ответа — не наступила: свёрнут, «{N} шага», без красного', () {
        final result = build(
          steps(),
          submissions: [application()],
        ).sections.single;

        expect(
          result.caption,
          const PlanSectionCaption(PlanSectionCaptionKind.count),
        );
        expect(result.expandedByDefault, isFalse);
        expect(result.steps.last.isPendingBranch, isTrue);
      });

      test('ответ пришёл — наступила: «срок прошёл», раскрыт', () {
        final result = build(
          steps(),
          submissions: [application(response: SubmissionResponse.refusal)],
        ).sections.single;

        expect(
          result.caption,
          PlanSectionCaption(
            PlanSectionCaptionKind.overdue,
            DateTime(2026, 9, 23),
          ),
        );
        expect(result.expandedByDefault, isTrue);
        expect(result.steps.last.isPendingBranch, isFalse);
      });
    });

    group('ветка без своего срока — лестница жалоб (Д-7)', () {
      const ifIdle = StepCondition(
        text: 'Если пристав бездействует или отказал',
        dependsOnStep: 1,
      );
      // Ожидание ответа — 2 рабочих дня от вручения 21.09: 23.09, прошёл.
      const shortWait = Deadline(
        kind: DeadlineKind.workingDays,
        value: 2,
        from: DeadlineFrom.delivery,
        submissionTemplateId: 'pet_osp',
      );

      /// Как `blk-search-wanted`: заявление, ожидание, жалоба начальнику ОСП.
      List<PlanStep> search({Deadline? wait}) => [
        step(1, blockId: 'search', documents: ['pet_osp']),
        step(2, blockId: 'search', kind: StepKind.wait, deadline: wait),
        branch(
          3,
          blockId: 'search',
          documents: ['complaint_ufssp'],
          condition: ifIdle,
        ),
      ];

      test('ответа нет, ожидание не истекло — свёрнут, «{N} шага»', () {
        final result = build(
          search(),
          submissions: [application()],
        ).sections.single;

        expect(
          result.caption,
          const PlanSectionCaption(PlanSectionCaptionKind.count),
        );
        expect(result.expandedByDefault, isFalse);
        expect(result.steps.last.isPendingBranch, isTrue);
      });

      test('после отказа (развилка S7 закрыта) — раскрыт', () {
        final result = build(
          search(),
          submissions: [application(response: SubmissionResponse.refusal)],
        ).sections.single;

        expect(result.steps.last.isPendingBranch, isFalse);
        expect(result.expandedByDefault, isTrue);
        expect(result.caption.kind, PlanSectionCaptionKind.count);
      });

      test('молчание, срок ожидания истёк — раскрыт', () {
        final result = build(
          search(wait: shortWait),
          submissions: [application()],
        ).sections.single;

        expect(result.steps.last.isPendingBranch, isFalse);
        expect(result.expandedByDefault, isTrue);
      });

      test('как blk-debt-calc-no-move: после отказа — не «выполнено»', () {
        final result = build(
          [
            step(1, blockId: 'search', documents: ['pet_osp']),
            branch(
              2,
              blockId: 'search',
              documents: ['complaint_ufssp'],
              condition: ifIdle,
            ),
          ],
          submissions: [application(response: SubmissionResponse.refusal)],
        ).sections.single;

        expect(
          result.caption,
          const PlanSectionCaption(PlanSectionCaptionKind.count),
        );
        expect(result.expandedByDefault, isTrue);
      });
    });

    test('ответ только по второму документу шага — ветка наступила', () {
      final result = build(
        [
          step(1, blockId: 'search', documents: ['pet_osp', 'pet_unknown']),
          branch(2, blockId: 'search', documents: ['complaint_ufssp']),
        ],
        submissions: [
          application(),
          Submission(
            templateId: 'pet_unknown',
            submittedAt: DateTime(2026, 9, 20),
            channel: SubmissionChannel.inPerson,
            response: SubmissionResponse.refusal,
            responseAt: DateTime(2026, 9, 24),
          ),
        ],
      ).sections.single;

      expect(result.steps.last.isPendingBranch, isFalse);
      expect(result.expandedByDefault, isTrue);
    });

    test('ожидание истекло в основных шагах — ветку раздела не открывает', () {
      // Ожидание ответа на иск — 2 рабочих дня от вручения 21.09: 23.09,
      // прошёл; в разделе своего ожидания нет, ответа по шагу 3 нет.
      final result = build(
        [
          step(1, documents: ['claim_court']),
          step(
            2,
            kind: StepKind.wait,
            deadline: const Deadline(
              kind: DeadlineKind.workingDays,
              value: 2,
              from: DeadlineFrom.delivery,
              submissionTemplateId: 'claim_court',
            ),
          ),
          step(3, blockId: 'search', documents: ['pet_osp']),
          branch(
            4,
            blockId: 'search',
            documents: ['complaint_ufssp'],
            condition: const StepCondition(
              text: 'Если отказ',
              dependsOnStep: 3,
            ),
          ),
        ],
        submissions: [
          Submission(
            templateId: 'claim_court',
            submittedAt: DateTime(2026, 9, 20),
            channel: SubmissionChannel.post,
            deliveredAt: DateTime(2026, 9, 21),
          ),
          application(),
        ],
      );

      final section = result.sections.single;
      expect(section.steps.last.isPendingBranch, isTrue);
      expect(section.expandedByDefault, isFalse);
    });

    group('план после развилки (AG-0039): подача раньше дня плана', () {
      /// Заявление подано до плана (19.09), отказ пришёл [refusedAt].
      Submission earlier(DateTime refusedAt) => Submission(
        templateId: 'pet_osp',
        submittedAt: DateTime(2026, 9, 5),
        channel: SubmissionChannel.post,
        deliveredAt: DateTime(2026, 9, 8),
        response: SubmissionResponse.refusal,
        responseAt: refusedAt,
      );
      List<PlanStep> steps() => [
        step(1, blockId: 'koap_5_35_1', documents: ['pet_osp']),
        branch(
          2,
          blockId: 'koap_5_35_1',
          documents: ['claim_court'],
          deadline: afterRefusal,
        ),
        branch(3, blockId: 'koap_5_35_1', documents: ['complaint_ufssp']),
      ];

      test('отказ до плана — ветки наступили, «подать до» в шапке', () {
        final result = build(
          steps(),
          submissions: [earlier(DateTime(2026, 9, 17))],
        ).sections.single;

        expect(result.steps.skip(1).map((s) => s.isPendingBranch), [
          false,
          false,
        ]);
        expect(
          result.caption,
          PlanSectionCaption(
            PlanSectionCaptionKind.submitBy,
            DateTime(2026, 9, 27),
          ),
        );
        expect(result.expandedByDefault, isTrue);
      });

      test('срок от отказа прошёл — «срок прошёл»', () {
        final result = build(
          steps(),
          submissions: [earlier(DateTime(2026, 9, 10))],
        ).sections.single;

        expect(
          result.caption,
          PlanSectionCaption(
            PlanSectionCaptionKind.overdue,
            DateTime(2026, 9, 20),
          ),
        );
      });
    });
  });

  group('подсказки о подаче', () {
    List<List<PlanSubmitHint>> hintsOf(List<PlanStepItem> steps) => [
      for (final step in steps) step.submitHints,
    ];

    test('ОСП и суд в одной группе — над первым шагом своего адресата', () {
      final data = build([
        // Госпошлина — без документов, не в счёт.
        step(1),
        step(2, documents: ['claim_court']),
        step(3, documents: ['pet_osp']),
        step(4, documents: ['claim_court_2', 'complaint_ufssp']),
      ]);

      expect(hintsOf(data.mainSteps), [
        <PlanSubmitHint>[],
        [PlanSubmitHint.court],
        [PlanSubmitHint.osp],
        <PlanSubmitHint>[],
      ]);
    });

    test('у одного шага оба адресата — ОСП, затем суд', () {
      final data = build([
        step(1, documents: ['claim_court', 'pet_osp']),
      ]);

      expect(data.mainSteps.single.submitHints, [
        PlanSubmitHint.osp,
        PlanSubmitHint.court,
      ]);
    });

    test('в разделе повторяется — своя группа', () {
      final data = build([
        step(1, documents: ['pet_osp']),
        step(2, blockId: 'search'),
        step(3, blockId: 'search', documents: ['complaint_ufssp']),
      ]);

      expect(data.mainSteps.single.submitHints, [PlanSubmitHint.osp]);
      expect(hintsOf(data.sections.single.steps), [
        <PlanSubmitHint>[],
        [PlanSubmitHint.osp],
      ]);
    });

    test('документ варианта «или» в счёт', () {
      final data = build([
        step(
          1,
          alternatives: const [
            StepAlternative(title: 'Иск', body: '', documents: ['claim_court']),
          ],
        ),
      ]);

      expect(data.mainSteps.single.submitHints, [PlanSubmitHint.court]);
    });

    test('unknown, null и документ вне каталога — ОСП или ничего', () {
      final data = build([
        step(1, documents: ['not_in_catalog']),
        step(2, documents: ['pet_unknown']),
        step(3, documents: ['pet_old_cache']),
      ]);

      expect(hintsOf(data.mainSteps), [
        <PlanSubmitHint>[],
        [PlanSubmitHint.osp],
        <PlanSubmitHint>[],
      ]);
    });

    test('S8-wait — документов из каталога в плане нет, подсказок нет', () {
      final data = PlanGrouping.build(
        plan: Plan(
          id: 'plan-w',
          caseId: PlanFixture.caseId,
          turnId: PlanFixture.turnId,
          version: 1,
          createdAt: PlanFixture.createdAt,
          algorithm: PlanAlgorithm.base,
          summary: 'Ждём',
          steps: [
            step(1, kind: StepKind.wait),
            step(2, documents: ['pet_osp']),
          ],
        ),
        caseTitle: PlanFixture.caseTitle,
        facts: facts(),
        catalog: catalog,
        resolver: resolver,
        today: PlanFixture.today,
      );

      expect(data.hasDocuments, isFalse);
      expect(data.mainSteps.map((s) => s.submitHints), everyElement(isEmpty));
    });

    test('архив — по тому же правилу', () {
      final steps = [
        step(1, documents: ['claim_court']),
      ];
      final data = build(steps, archive: const PlanVersionArchive(version: 1));

      expect(data.mainSteps.single.submitHints, [PlanSubmitHint.court]);
    });
  });

  test('«Скачать все» — документы основных шагов и разделов', () {
    final data = build([
      step(1, documents: ['pet_osp']),
      step(2, blockId: 'search', documents: ['claim_court']),
    ]);

    expect(DownloadBundle.fromPlan(data).ready.map((doc) => doc.templateId), [
      'pet_osp',
      'claim_court',
    ]);
  });
}
