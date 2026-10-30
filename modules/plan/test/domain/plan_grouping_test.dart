import 'package:alimony_core/alimony_core.dart';
import 'package:flutter_test/flutter_test.dart';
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

  group('Группы', () {
    test('now → «сейчас», if с условием → «если», порядок шагов — модели', () {
      final data = build(PlanFixture.withDocuments());

      expect(data.groups.map((g) => g.kind), [
        PlanGroupKind.now,
        PlanGroupKind.conditional,
      ]);
      expect(data.groups.first.steps.map((s) => s.number), [1, 2]);
      expect(
        data.groups.last.steps.single.condition,
        'Пришла отписка или срок истёк',
      );
    });

    test('later — своя группа; пустых групп нет', () {
      final data = build(
        PlanFixture.withDocuments(
          steps: [
            PlanFixture.step(n: 1, phase: PlanPhase.later),
            PlanFixture.step(n: 2, phase: PlanPhase.later),
          ],
        ),
      );

      expect(data.groups.single.kind, PlanGroupKind.later);
      expect(data.groups.single.steps, hasLength(2));
    });

    test('незнакомая группа и if без условия — «сейчас»', () {
      final data = build(
        PlanFixture.withDocuments(
          steps: [
            PlanFixture.step(n: 1, phase: PlanPhase.unknown),
            PlanFixture.step(n: 2, phase: PlanPhase.conditional),
          ],
        ),
      );

      expect(data.groups.single.kind, PlanGroupKind.now);
      expect(data.groups.single.steps.map((s) => s.condition), [null, null]);
    });

    test('нет шагов — нет групп', () {
      expect(build(PlanFixture.withDocuments(steps: [])).groups, isEmpty);
    });
  });

  group('Строки документов', () {
    test('ready, missing по missing_fields, без шаблона — noTemplate', () {
      final data = build(PlanFixture.withDocuments());
      final base = data.groups.first.steps.first.documents;
      final complaint = data.groups.last.steps.single.documents.single;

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

      expect(
        data.groups.single.steps.single.documents.map((d) => d.templateId),
        ['req_ip_status_info'],
      );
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
      expect(data.groups.first.steps.first.dueDate, isNull);
      expect(data.groups.first.steps.first.showsWaitBadge, isFalse);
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
      final wait = data.groups.first.steps.first;

      expect(wait.deadline, isNotNull);
      expect(wait.dueDate, isNull);
      expect(wait.showsWaitBadge, isFalse);
      expect(data.nearestDeadline, isNull);
    });

    test('шаг wait с подачей — дата и бейдж, это же ближайший срок', () {
      final data = build(PlanFixture.waiting());
      final wait = data.groups.first.steps.first;

      expect(data.hasDocuments, isFalse);
      // Вручено 18.09 (пт) + 16 рабочих дней.
      expect(wait.dueDate, DateTime(2026, 10, 12));
      expect(wait.showsWaitBadge, isTrue);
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
      final wait = data.groups.first.steps.first;

      expect(wait.dueDate, isNull);
      expect(wait.showsWaitBadge, isFalse);
      expect(data.nearestDeadline, isNull);
    });

    test('дата у шага не wait — без бейджа', () {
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
      final step = data.groups.single.steps.single;

      expect(step.dueDate, DateTime(2026, 10, 12));
      expect(step.showsWaitBadge, isFalse);
    });
  });

  group('Прошедший срок (⏳ Q42)', () {
    test('дата раньше сегодня — как непосчитанная: без даты и бейджа', () {
      final data = build(PlanFixture.waiting(), today: DateTime(2026, 10, 13));
      final wait = data.groups.first.steps.first;

      expect(wait.dueDate, isNull);
      expect(wait.showsWaitBadge, isFalse);
      expect(data.nearestDeadline, isNull);
    });

    test('срок сегодня — ещё не прошёл', () {
      final data = build(PlanFixture.waiting(), today: DateTime(2026, 10, 12));

      expect(data.groups.first.steps.first.showsWaitBadge, isTrue);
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
      expect(data.groups.single.steps.first.dueDate, isNull);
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
        ).groups.first.steps.first.documents.map((d) => d.status).toList();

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
        data.groups.last.steps.single.documents.single.status,
        PlanDocumentStatus.noTemplate,
      );
    });
  });
}
