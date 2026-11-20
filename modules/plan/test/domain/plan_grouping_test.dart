import 'package:alimony_core/alimony_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plan/domain/entities/plan_block_answer.dart';
import 'package:plan/domain/entities/plan_screen_data.dart';
import 'package:plan/domain/plan_grouping.dart';

import '../support/plan_fixture.dart';

void main() {
  final resolver = DeadlineResolver(WorkingDayCalendar.ru());

  PlanScreenData build(Plan plan, {Facts? facts, DateTime? today}) =>
      PlanGrouping.build(
        plan: plan,
        caseTitle: PlanFixture.caseTitle,
        facts: facts ?? PlanFixture.caseEntity().facts,
        catalog: PlanFixture.catalog,
        resolver: resolver,
        today: today ?? PlanFixture.today,
      );

  group('Шаги подряд (D73)', () {
    test('по n, групп нет; условие — у ветки при любом phase', () {
      final data = build(PlanFixture.withDocuments());

      expect(data.allSteps.map((s) => s.number), [1, 2, 3]);
      expect(data.allSteps.map((s) => s.condition), [
        null,
        null,
        'Пришла отписка или срок истёк',
      ]);
    });

    test('порядок — по n, а не по месту в списке модели', () {
      final data = build(
        PlanFixture.withDocuments(
          steps: [
            PlanFixture.step(n: 2, phase: PlanPhase.later),
            PlanFixture.step(n: 1),
          ],
        ),
      );

      expect(data.allSteps.map((s) => s.number), [1, 2]);
    });

    test('условие при phase: now и unknown — тоже ветка', () {
      final data = build(
        PlanFixture.withDocuments(
          steps: [
            PlanFixture.step(
              n: 1,
              condition: const StepCondition(text: 'Если отказали'),
            ),
            PlanFixture.step(
              n: 2,
              phase: PlanPhase.unknown,
              condition: const StepCondition(text: 'Если не ответили'),
            ),
          ],
        ),
      );

      expect(data.allSteps.map((s) => s.condition), [
        'Если отказали',
        'Если не ответили',
      ]);
    });

    test('план без wait и condition — шаги без бейджей и плашек', () {
      final data = build(
        PlanFixture.withDocuments(
          steps: [PlanFixture.step(n: 1), PlanFixture.step(n: 2)],
        ),
      );

      expect(data.allSteps.map((s) => s.condition), [null, null]);
      expect(data.allSteps.map((s) => s.deadlineBadge), [
        PlanDeadlineBadge.none,
        PlanDeadlineBadge.none,
      ]);
      expect(data.allSteps.map((s) => s.replyTarget), [null, null]);
    });

    test('нет шагов — пустой список', () {
      expect(build(PlanFixture.withDocuments(steps: [])).allSteps, isEmpty);
    });
  });

  group('Смена статуса с S8 (AG-0048, D84)', () {
    test('switch_status: not_opened у «Окончено» — действие', () {
      final data = build(
        PlanFixture.closedLost(),
        facts: PlanFixture.closedFacts,
      );

      expect(data.allSteps.map((s) => s.statusSwitch), [
        null,
        null,
        EnforcementStatus.notOpened,
      ]);
    });

    test('дело уже не «Окончено» или значение незнакомое — действия нет', () {
      final notOpened = build(
        PlanFixture.closedLost(),
        facts: const Facts(
          enforcement: Enforcement(status: EnforcementStatus.notOpened),
        ),
      );
      final unknown = build(
        PlanFixture.withDocuments(
          steps: [
            PlanFixture.step(n: 1, switchStatus: EnforcementStatus.unknown),
          ],
        ),
        facts: PlanFixture.closedFacts,
      );

      expect(notOpened.allSteps.last.statusSwitch, isNull);
      expect(unknown.allSteps.single.statusSwitch, isNull);
    });

    test('прежняя версия — действия нет', () {
      final data = PlanGrouping.build(
        plan: PlanFixture.closedLost(),
        caseTitle: PlanFixture.caseTitle,
        facts: PlanFixture.closedFacts,
        catalog: PlanFixture.catalog,
        resolver: resolver,
        today: PlanFixture.today,
        archive: const PlanVersionArchive(version: 1),
      );

      expect(data.allSteps.last.statusSwitch, isNull);
    });
  });

  group('«Пришёл ответ» (D73)', () {
    Submission submission({String? id}) => Submission(
      id: id,
      templateId: 'req_ip_status_info',
      submittedAt: DateTime(2026, 9, 21),
      channel: SubmissionChannel.post,
    );

    test('подачи нет — документ шага depends_on_step, без подачи', () {
      final target = build(PlanFixture.withDocuments())
          .allSteps
          .last
          .replyTarget;

      expect(target?.templateId, 'req_ip_status_info');
      expect(target?.submission, isNull);
    });

    test('подача с id — её правка', () {
      final sent = submission(id: 'sub-1');
      final target = build(
        PlanFixture.withDocuments(),
        facts: Facts(submissions: [sent]),
      ).allSteps.last.replyTarget;

      expect(target?.submission, sent);
    });

    test('подача до дня плана — S9: старую подачу не перезаписываем', () {
      final old = Submission(
        id: 'sub-old',
        templateId: 'req_ip_status_info',
        submittedAt: DateTime(2026, 8, 10),
        channel: SubmissionChannel.post,
      );
      final target = build(
        PlanFixture.withDocuments(),
        facts: Facts(submissions: [old]),
      ).allSteps.last.replyTarget;

      expect(target?.templateId, 'req_ip_status_info');
      expect(target?.submission, isNull);
    });

    test('подача без id — как не подавали: S9', () {
      final target = build(
        PlanFixture.withDocuments(),
        facts: Facts(submissions: [submission()]),
      ).allSteps.last.replyTarget;

      expect(target?.submission, isNull);
    });

    test('шаг без документа или несуществующий шаг — кнопки нет', () {
      final data = build(
        PlanFixture.withDocuments(
          steps: [
            PlanFixture.step(n: 1),
            PlanFixture.step(
              n: 2,
              condition: const StepCondition(text: 'Если', dependsOnStep: 1),
            ),
            PlanFixture.step(
              n: 3,
              condition: const StepCondition(text: 'Если', dependsOnStep: 9),
            ),
            PlanFixture.step(
              n: 4,
              condition: const StepCondition(text: 'Если'),
            ),
          ],
        ),
      );

      expect(data.allSteps.map((s) => s.replyTarget), everyElement(isNull));
    });

    group('ответы по шагам спецблока (AG-0039)', () {
      PlanScreenData withBank(Plan plan, {Facts? facts}) => PlanGrouping.build(
        plan: plan,
        caseTitle: PlanFixture.caseTitle,
        facts: facts ?? PlanFixture.caseEntity().facts,
        catalog: PlanFixture.catalog,
        resolver: resolver,
        today: PlanFixture.today,
        bank: PlanFixture.blockBank,
      );

      Submission answered(
        String templateId, {
        SubmissionResponse response = SubmissionResponse.refusal,
        DateTime? submittedAt,
      }) => Submission(
        id: 'sub-$templateId',
        templateId: templateId,
        submittedAt: submittedAt ?? DateTime(2026, 9, 21),
        channel: SubmissionChannel.post,
        response: response,
        responseAt: DateTime(2026, 9, 24),
        refusalKind: RefusalKind.unmotivated,
      );

      test('подача этого плана с ответом по документу шага блока', () {
        final data = withBank(
          PlanFixture.withBlockReply(),
          facts: Facts(submissions: [answered('req_ip_status_info')]),
        );

        expect(data.blockAnswers, [
          PlanBlockAnswer(
            blockId: 'koap_5_35_1',
            templateId: 'req_ip_status_info',
            stepNumber: 1,
            response: SubmissionResponse.refusal,
            responseAt: DateTime(2026, 9, 24),
            refusalKind: RefusalKind.unmotivated,
          ),
        ]);
      });

      test('без ответа, до дня плана, базовый шаг, блок вне банка — нет', () {
        expect(
          withBank(
            PlanFixture.withBlockReply(),
            facts: Facts(
              submissions: [
                answered(
                  'req_ip_status_info',
                  response: SubmissionResponse.none,
                ),
                answered(
                  'pet_property_financial_check',
                  submittedAt: DateTime(2026, 8, 10),
                ),
              ],
            ),
          ).blockAnswers,
          isEmpty,
        );
        final facts = Facts(submissions: [answered('req_ip_status_info')]);
        expect(
          withBank(PlanFixture.withDocuments(), facts: facts).blockAnswers,
          isEmpty,
        );
        expect(
          withBank(
            PlanFixture.withBlockReply(blockId: 'ghost'),
            facts: facts,
          ).blockAnswers,
          isEmpty,
        );
        expect(
          build(PlanFixture.withBlockReply(), facts: facts).blockAnswers,
          isEmpty,
        );
      });

      test('прежняя версия — ответов нет', () {
        final data = PlanGrouping.build(
          plan: PlanFixture.withBlockReply(),
          caseTitle: PlanFixture.caseTitle,
          facts: Facts(submissions: [answered('req_ip_status_info')]),
          catalog: PlanFixture.catalog,
          resolver: resolver,
          today: PlanFixture.today,
          archive: const PlanVersionArchive(version: 1),
          bank: PlanFixture.blockBank,
        );

        expect(data.blockAnswers, isEmpty);
      });
    });

    group('PlanBlockAnswer.firstChanged (AG-0039)', () {
      PlanBlockAnswer answer(
        String blockId, {
        int step = 1,
        SubmissionResponse response = SubmissionResponse.refusal,
        DateTime? at,
        RefusalKind? refusalKind,
      }) => PlanBlockAnswer(
        blockId: blockId,
        templateId: 'doc-$blockId',
        stepNumber: step,
        response: response,
        responseAt: at ?? DateTime(2026, 9, 24),
        refusalKind: refusalKind,
      );

      test('появился, сменился вид, дата или вид отказа — изменение', () {
        final old = answer('search');

        expect(PlanBlockAnswer.firstChanged([], [old]), old);
        final kind = answer('search', response: SubmissionResponse.formalReply);
        expect(PlanBlockAnswer.firstChanged([old], [kind]), kind);
        final date = answer('search', at: DateTime(2026, 9, 25));
        expect(PlanBlockAnswer.firstChanged([old], [date]), date);
        final motivated = answer('search', refusalKind: RefusalKind.motivated);
        expect(PlanBlockAnswer.firstChanged([old], [motivated]), motivated);
        final unmotivated = answer(
          'search',
          refusalKind: RefusalKind.unmotivated,
        );
        expect(
          PlanBlockAnswer.firstChanged([motivated], [unmotivated]),
          unmotivated,
        );
      });

      test('то же или стёрто — изменения нет', () {
        final old = answer('search');

        expect(PlanBlockAnswer.firstChanged([old], [answer('search')]), isNull);
        expect(PlanBlockAnswer.firstChanged([old], []), isNull);
      });

      test('несколько блоков — первый в порядке шагов', () {
        final first = answer('search', step: 2);
        final second = answer('koap_5_35_1', step: 5);

        expect(PlanBlockAnswer.firstChanged([], [first, second]), first);
      });

      test('отпечаток — документ, вид, дата ответа и вид отказа', () {
        final at = DateTime(2026, 9, 24).toUtc().toIso8601String();
        expect(answer('search').fingerprint, 'doc-search:refusal:$at:');
        expect(
          answer('search', refusalKind: RefusalKind.motivated).fingerprint,
          'doc-search:refusal:$at:motivated',
        );
        expect(
          answer('search').fingerprint,
          isNot(answer('search', at: DateTime(2026, 9, 25)).fingerprint),
        );
      });
    });

    test('прежняя версия — кнопки нет, плашки «устарел» тоже', () {
      final data = PlanGrouping.build(
        plan: PlanFixture.withDocuments(),
        caseTitle: PlanFixture.caseTitle,
        facts: PlanFixture.caseEntity().facts,
        catalog: PlanFixture.catalog,
        resolver: resolver,
        today: PlanFixture.today,
        archive: const PlanVersionArchive(version: 1),
        staleSince: DateTime(2026, 9, 25),
      );

      expect(data.allSteps.last.replyTarget, isNull);
      expect(data.staleSince, isNull);
    });

    test('статус производства для чипс S5 — из фактов дела (D73)', () {
      expect(
        build(
          PlanFixture.withDocuments(),
          facts: const Facts(
            enforcement: Enforcement(status: EnforcementStatus.notOpened),
          ),
        ).enforcementStatus,
        EnforcementStatus.notOpened,
      );
      expect(
        build(
          PlanFixture.withDocuments(),
          facts: const Facts(),
        ).enforcementStatus,
        isNull,
      );
    });

    test('текущий план — staleSince как передали', () {
      final data = PlanGrouping.build(
        plan: PlanFixture.withDocuments(),
        caseTitle: PlanFixture.caseTitle,
        facts: PlanFixture.caseEntity().facts,
        catalog: PlanFixture.catalog,
        resolver: resolver,
        today: PlanFixture.today,
        staleSince: DateTime(2026, 9, 25),
      );

      expect(data.staleSince, DateTime(2026, 9, 25));
    });
  });

  group('Строки документов', () {
    test('ready, missing по missing_fields, без шаблона — noTemplate', () {
      final data = build(PlanFixture.withDocuments());
      final base = data.allSteps.first.documents;
      final complaint = data.allSteps.last.documents.single;

      expect(base.map((d) => d.status), [
        PlanDocumentStatus.ready,
        PlanDocumentStatus.ready,
        PlanDocumentStatus.missing,
      ]);
      expect(base.first.title, 'Заявление о ходе производства');
      expect(complaint.status, PlanDocumentStatus.noTemplate);
    });

    test('все документы не из каталога — S8-wait, а не «0 документов»', () {
      final plan = PlanFixture.withDocuments(
        steps: [
          PlanFixture.step(n: 1, documents: const ['req_unknown']),
        ],
      );
      final data = build(
        Plan(
          id: plan.id,
          caseId: plan.caseId,
          turnId: plan.turnId,
          version: plan.version,
          createdAt: plan.createdAt,
          algorithm: plan.algorithm,
          summary: plan.summary,
          steps: plan.steps,
          documents: const [
            PlanDocument(templateId: 'req_unknown', required: true),
          ],
        ),
      );

      expect(data.documentCount, 0);
      expect(data.hasDocuments, isFalse);
    });

    test('template_id не из каталога — строка скрыта и не считается', () {
      final data = build(
        PlanFixture.withDocuments(
          steps: [
            PlanFixture.step(
              n: 1,
              documents: const ['req_ip_status_info', 'req_unknown'],
            ),
          ],
        ),
      );

      expect(data.allSteps.single.documents.map((d) => d.templateId), [
        'req_ip_status_info',
      ]);
    });
  });

  group('Резюме', () {
    test('шагов — все, документов — из каталога, есть документы', () {
      final data = build(PlanFixture.withDocuments());

      expect(data.stepCount, 3);
      expect(data.documentCount, 4);
      expect(data.hasDocuments, isTrue);
      expect(data.warnings, hasLength(1));
      expect(data.assumptions, hasLength(1));
      expect(data.algorithm, PlanAlgorithm.base);
    });

    test('без подачи срок относительный — ближайшего срока нет', () {
      final data = build(PlanFixture.withDocuments());

      expect(data.nearestDeadline, isNull);
      expect(data.allSteps.first.dueDate, isNull);
      expect(data.allSteps.first.deadlineBadge, PlanDeadlineBadge.none);
    });
  });

  group('S8-wait', () {
    test('прежняя версия (D72) — срок относительный: без даты, бейджа и ближайшего', () {
      final data = PlanGrouping.build(
        plan: PlanFixture.waiting(),
        caseTitle: PlanFixture.caseTitle,
        facts: PlanFixture.caseEntity().facts,
        catalog: PlanFixture.catalog,
        resolver: resolver,
        today: PlanFixture.today,
        archive: const PlanVersionArchive(version: 1),
      );
      final wait = data.allSteps.first;

      expect(wait.deadline, isNotNull);
      expect(wait.dueDate, isNull);
      expect(wait.deadlineBadge, PlanDeadlineBadge.none);
      expect(data.nearestDeadline, isNull);
    });

    test('шаг wait с подачей — дата и бейдж, это же ближайший срок', () {
      final data = build(PlanFixture.waiting());
      final wait = data.allSteps.first;

      expect(data.hasDocuments, isFalse);
      // Вручено 18.09 (пт) + 16 рабочих дней.
      expect(wait.dueDate, DateTime(2026, 10, 12));
      expect(wait.deadlineBadge, PlanDeadlineBadge.reply);
      expect(data.nearestDeadline, DateTime(2026, 10, 12));
    });

    test('нет delivered_at — нет даты и бейджа', () {
      final data = build(
        PlanFixture.waiting(),
        facts: PlanFixture.caseEntity(
          submissions: [
            Submission(
              templateId: 'req_ip_status_info',
              submittedAt: DateTime(2026, 9, 18),
              channel: SubmissionChannel.post,
            ),
          ],
        ).facts,
      );
      final wait = data.allSteps.first;

      expect(wait.dueDate, isNull);
      expect(wait.deadlineBadge, PlanDeadlineBadge.none);
      expect(data.nearestDeadline, isNull);
    });

    test('дата у шага не wait — «ПОДАТЬ ДО» (D74), строки срока нет', () {
      final data = build(
        PlanFixture.withDocuments(
          steps: [
            PlanFixture.step(
              n: 1,
              deadline: const Deadline(
                kind: DeadlineKind.workingDays,
                value: 16,
                from: DeadlineFrom.delivery,
                submissionTemplateId: 'req_ip_status_info',
              ),
            ),
          ],
        ),
      );
      final step = data.allSteps.single;

      expect(step.dueDate, DateTime(2026, 10, 12));
      expect(step.deadlineBadge, PlanDeadlineBadge.submit);
    });
  });

  group('Прошедший срок (⏳ Q42)', () {
    test('дата раньше сегодня — как непосчитанная: без даты и бейджа', () {
      final data = build(PlanFixture.waiting(), today: DateTime(2026, 10, 13));
      final wait = data.allSteps.first;

      expect(wait.dueDate, isNull);
      expect(wait.deadlineBadge, PlanDeadlineBadge.none);
      expect(data.nearestDeadline, isNull);
    });

    test('срок сегодня — ещё не прошёл', () {
      final data = build(PlanFixture.waiting(), today: DateTime(2026, 10, 12));

      expect(data.allSteps.first.deadlineBadge, PlanDeadlineBadge.reply);
      expect(data.nearestDeadline, DateTime(2026, 10, 12));
    });

    test('ближайший — из оставшихся, прошедшие не считаются', () {
      final data = build(
        PlanFixture.withDocuments(
          steps: [
            PlanFixture.step(
              n: 1,
              deadline: const Deadline(
                kind: DeadlineKind.calendarDays,
                value: 1,
                from: DeadlineFrom.delivery,
                submissionTemplateId: 'req_ip_status_info',
              ),
            ),
            PlanFixture.step(
              n: 2,
              deadline: const Deadline(
                kind: DeadlineKind.workingDays,
                value: 16,
                from: DeadlineFrom.delivery,
                submissionTemplateId: 'req_ip_status_info',
              ),
            ),
          ],
        ),
      );

      // 18.09 + 1 сутки = 19.09 — прошло; 12.10 — впереди.
      expect(data.allSteps.first.dueDate, isNull);
      expect(data.nearestDeadline, DateTime(2026, 10, 12));
    });
  });
  group('ПОДАНО (AG-0022)', () {
    Submission submitted(String templateId, DateTime submittedAt) => Submission(
      templateId: templateId,
      submittedAt: submittedAt,
      deliveredAt: submittedAt,
      channel: SubmissionChannel.inPerson,
    );

    List<PlanDocumentStatus> baseStatuses(List<Submission> submissions) =>
        build(
          PlanFixture.withDocuments(),
          facts: Facts(submissions: submissions),
        ).allSteps.first.documents.map((d) => d.status).toList();

    test('подача в день плана — submitted, важнее missing', () {
      final planDay = PlanFixture.createdAt.toLocal();
      final day = DateTime(planDay.year, planDay.month, planDay.day);

      expect(
        baseStatuses([
          submitted('req_ip_status_info', day),
          submitted('pet_arrest_accounts_property', day),
        ]),
        [
          PlanDocumentStatus.submitted,
          PlanDocumentStatus.ready,
          PlanDocumentStatus.submitted,
        ],
      );
    });

    test('подача до плана (из анкеты) — как была', () {
      expect(
        baseStatuses([submitted('req_ip_status_info', DateTime(2026, 9, 10))]),
        [
          PlanDocumentStatus.ready,
          PlanDocumentStatus.ready,
          PlanDocumentStatus.missing,
        ],
      );
    });

    test('без шаблона — noTemplate, даже если подан', () {
      final data = build(
        PlanFixture.withDocuments(),
        facts: Facts(
          submissions: [submitted('complaint_osp_head', DateTime(2026, 9, 24))],
        ),
      );

      expect(
        data.allSteps.last.documents.single.status,
        PlanDocumentStatus.noTemplate,
      );
    });
  });
}
