import 'package:alimony_core/alimony_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plan/domain/entities/download_bundle.dart';
import 'package:plan/domain/entities/plan_block_section.dart';
import 'package:plan/domain/entities/plan_screen_data.dart';
import 'package:plan/domain/plan_grouping.dart';
import 'package:plan/domain/plan_guides.dart';
import 'package:reference/reference.dart';

import '../support/plan_fixture.dart';

/// «Административный иск» на S8 (D83, SPEC AG-0047 §4, §6, §9): срок от
/// последнего ответа, ходатайство и пилюля при прошедшем сроке, PDF шага,
/// предупреждение блока и «Сначала подать жалобы».
void main() {
  final resolver = DeadlineResolver(WorkingDayCalendar.ru());
  // «Сегодня» на кадрах SPEC.
  final today = DateTime(2026, 11, 18);

  PlanScreenData build({
    Plan? plan,
    DateTime? lastReplyAt,
    QuestionBank? bank,
    PlanVersionArchive? archive,
    DateTime? archivedAt,
  }) => PlanGrouping.build(
    plan: plan ?? PlanFixture.withAdminClaim(),
    caseTitle: PlanFixture.caseTitle,
    facts: const Facts(),
    catalog: PlanFixture.adminClaimCatalog,
    resolver: resolver,
    today: today,
    bank: bank ?? PlanFixture.adminClaimBank,
    anchors: DeadlineAnchors(lastReply: lastReplyAt),
    archive: archive,
    archivedAt: archivedAt,
  );

  PlanStepItem claimOf(PlanScreenData data) =>
      data.allSteps.firstWhere((step) => step.planNumber == 4);

  List<String> idsOf(PlanStepItem step) => [
    for (final document in step.documents) document.templateId,
  ];

  group('срок иска от последнего ответа (q22_3)', () {
    test('ответ 06.11 — «ПОДАТЬ ДО 20.11», один документ', () {
      final data = build(lastReplyAt: DateTime(2026, 11, 6));
      final claim = claimOf(data);

      expect(claim.dueDate, DateTime(2026, 11, 20));
      expect(claim.deadlineBadge, PlanDeadlineBadge.submit);
      expect(idsOf(claim), ['claim_admin_mock']);
      expect(
        data.sections.single.caption.kind,
        PlanSectionCaptionKind.submitBy,
      );
      expect(data.nearestDeadline, DateTime(2026, 11, 20));
    });

    test(
      'ответ 23.10 — срок 09.11 прошёл: пилюля и ходатайство с подписью',
      () {
        final data = build(lastReplyAt: DateTime(2026, 10, 23));
        final claim = claimOf(data);

        expect(claim.dueDate, isNull);
        expect(claim.deadlineBadge, PlanDeadlineBadge.overdue);
        expect(claim.showsBadge, isTrue);
        expect(idsOf(claim), ['claim_admin_mock', 'pet_restore_deadline_mock']);
        expect(claim.documents.map((d) => d.isOverdueOnly), [false, true]);
        expect(claim.overdueDate, DateTime(2026, 11, 9));
        final section = data.sections.single;
        expect(section.caption.kind, PlanSectionCaptionKind.overdue);
        expect(section.expandedByDefault, isTrue);
      },
    );

    test('ходатайство в «Скачать все» — только когда показано', () {
      List<String> readyOf(PlanScreenData data) => [
        for (final document in DownloadBundle.fromPlan(data).ready)
          document.templateId,
      ];

      expect(
        readyOf(build(lastReplyAt: DateTime(2026, 10, 23))),
        contains('pet_restore_deadline_mock'),
      );
      expect(
        readyOf(build(lastReplyAt: DateTime(2026, 11, 6))),
        isNot(contains('pet_restore_deadline_mock')),
      );
    });

    test('метрика документов — ходатайство только при прошедшем сроке', () {
      final overdue = build(lastReplyAt: DateTime(2026, 10, 23));
      final onTime = build(lastReplyAt: DateTime(2026, 11, 6));
      final inaction = build();
      final archived = build(
        lastReplyAt: DateTime(2026, 10, 23),
        archive: const PlanVersionArchive(version: 1),
      );

      // В срок, бездействие и прежняя версия — на один документ меньше:
      // строки ходатайства на экране нет, в шапке его тоже нет.
      expect(onTime.documentCount, overdue.documentCount - 1);
      expect(inaction.documentCount, onTime.documentCount);
      expect(archived.documentCount, onTime.documentCount);
      expect(
        onTime.documentCount,
        {
          for (final step in onTime.allSteps)
            for (final document in step.documents) document.templateId,
        }.length,
      );
    });

    test('срок прошёл — пояснение к ходатайству последней плашкой (D89)', () {
      const motion = 'Без ходатайства о восстановлении срока суд вернёт иск.';
      final bank = QuestionBank(
        version: 'v5',
        questions: const [],
        blocks: [
          for (final block in PlanFixture.adminClaimBank.blocks)
            QuestionBlock(
              id: block.id,
              title: block.title,
              hint: block.hint,
              order: block.order,
              notes: [
                ...block.notes,
                const BlockNote(
                  code: 'overdue_motion',
                  tone: BlockNoteTone.neutral,
                  text: motion,
                ),
              ],
            ),
        ],
      );
      List<String> notesOf(DateTime? lastReplyAt) => [
        for (final note in claimOf(
          build(lastReplyAt: lastReplyAt, bank: bank),
        ).notes)
          note.text,
      ];

      expect(notesOf(DateTime(2026, 10, 23)).last, motion);
      expect(notesOf(DateTime(2026, 11, 6)), isNot(contains(motion)));
      expect(notesOf(null), isNot(contains(motion)));
    });

    test('бездействие — даты нет: ни «ПОДАТЬ ДО», ни ходатайства', () {
      final claim = claimOf(build());

      expect(claim.dueDate, isNull);
      expect(claim.deadlineBadge, PlanDeadlineBadge.none);
      expect(idsOf(claim), ['claim_admin_mock']);
    });

    test('бездействие от модели — deadline: null, ходатайства нет', () {
      final claim = claimOf(
        build(
          plan: PlanFixture.withAdminClaim(claimDeadline: null),
          lastReplyAt: DateTime(2026, 10, 23),
        ),
      );

      expect(claim.deadlineBadge, PlanDeadlineBadge.none);
      expect(idsOf(claim), ['claim_admin_mock']);
    });

    test('прежняя версия — без дат и без ходатайства', () {
      final claim = claimOf(
        build(
          lastReplyAt: DateTime(2026, 10, 23),
          archive: const PlanVersionArchive(version: 1),
        ),
      );

      expect(claim.deadlineBadge, PlanDeadlineBadge.none);
      expect(idsOf(claim), ['claim_admin_mock']);
    });

    test('прошедший срок шага без overdue_documents — как раньше (Q42)', () {
      final plan = PlanFixture.withDocuments(
        steps: [
          PlanFixture.step(
            n: 1,
            kind: StepKind.document,
            documents: PlanFixture.baseDocuments,
            deadline: PlanFixture.lastReplyDeadline,
          ),
        ],
      );
      final step = PlanGrouping.build(
        plan: plan,
        caseTitle: PlanFixture.caseTitle,
        facts: const Facts(),
        catalog: PlanFixture.catalog,
        resolver: resolver,
        today: today,
        anchors: DeadlineAnchors(lastReply: DateTime(2026, 10, 23)),
      ).mainSteps.single;

      expect(step.deadlineBadge, PlanDeadlineBadge.none);
      expect(step.overdueDate, DateTime(2026, 11, 9));
    });
  });

  group('PDF шага (admin_claim_guide)', () {
    test('ссылка-файл — PDF шага, не сайт', () {
      final claim = claimOf(build());

      expect(claim.guideId, PlanGuides.adminClaim);
      expect(claim.links, isEmpty);
    });

    test('в архиве — PDF работает (справка)', () {
      final claim = claimOf(
        build(archive: const PlanVersionArchive(version: 1)),
      );

      expect(claim.guideId, PlanGuides.adminClaim);
    });
  });

  group('предупреждение блока «Досудебный этап не пройден»', () {
    test('из банка — заголовок и текст клиента, кнопка к первой жалобе', () {
      final section = build().sections.single;

      expect(section.warnings, const [
        PlanBlockWarning(
          code: 'pretrial_not_passed',
          title: 'Досудебный этап не пройден',
          text: 'Сейчас суд может вернуть иск.',
          complaintStep: 2,
        ),
      ]);
    });

    test('жалоб в основных шагах нет — без кнопки (К-40)', () {
      final section = build(
        plan: PlanFixture.withAdminClaim(withComplaint: false),
      ).sections.single;

      expect(section.warnings.single.complaintStep, isNull);
    });

    test('жалоба в варианте «или» основного шага — цель кнопки', () {
      final plan = PlanFixture.withAdminClaim(withComplaint: false);
      final withAlternative = Plan(
        id: plan.id,
        caseId: plan.caseId,
        turnId: plan.turnId,
        version: plan.version,
        createdAt: plan.createdAt,
        algorithm: plan.algorithm,
        summary: plan.summary,
        blocks: plan.blocks,
        steps: [
          ...plan.steps,
          PlanFixture.step(
            n: 7,
            alternatives: const [
              StepAlternative(title: 'А', body: ''),
              StepAlternative(
                title: 'Б',
                body: '',
                documents: ['complaint_osp_head'],
              ),
            ],
          ),
        ],
      );

      expect(
        build(plan: withAlternative)
            .sections
            .single
            .warnings
            .single
            .complaintStep,
        7,
      );
    });

    test('только чтение — без кнопки, предупреждение остаётся', () {
      for (final data in [
        build(archive: const PlanVersionArchive(version: 1)),
        build(archivedAt: DateTime(2026, 11, 10)),
      ]) {
        final warning = data.sections.single.warnings.single;

        expect(warning.title, 'Досудебный этап не пройден');
        expect(warning.complaintStep, isNull);
      }
    });

    test('кода нет в банке и текст пустой — предупреждения нет', () {
      final bank = QuestionBank(
        version: 'v3',
        questions: const [],
        blocks: [
          QuestionBlock(
            id: 'admin_claim',
            title: 'Административный иск',
            hint: '',
            order: 1,
          ),
        ],
      );

      expect(build(bank: bank).sections.single.warnings, isEmpty);
    });

    test('кода нет в банке, текст модели есть — без заголовка и кнопки', () {
      final bank = QuestionBank(
        version: 'v3',
        questions: const [],
        blocks: [
          QuestionBlock(
            id: 'admin_claim',
            title: 'Административный иск',
            hint: '',
            order: 1,
          ),
        ],
      );
      final data = build(
        bank: bank,
        plan: PlanFixture.withAdminClaim(
          blockWarnings: const [
            PlanWarning(code: 'pretrial_not_passed', text: 'Текст модели'),
          ],
        ),
      );

      expect(data.sections.single.warnings, const [
        PlanBlockWarning(code: 'pretrial_not_passed', text: 'Текст модели'),
      ]);
    });

    test('досудебный этап пройден — предупреждений нет', () {
      final data = build(plan: PlanFixture.withAdminClaim(blockWarnings: []));

      expect(data.sections.single.warnings, isEmpty);
    });
  });
}
