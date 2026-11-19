import 'package:alimony_core/alimony_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plan/domain/entities/plan_screen_data.dart';
import 'package:plan/domain/plan_blocks.dart';
import 'package:plan/domain/plan_grouping.dart';
import 'package:reference/reference.dart';

import '../support/plan_fixture.dart';

/// Содержимое шага спецблока на S8 (D74, AG-0038): вид срока, плашки,
/// чек-лист, сайты, варианты «или».
void main() {
  final resolver = DeadlineResolver(WorkingDayCalendar.ru());

  PlanScreenData build(Plan plan, {QuestionBank? bank, Facts? facts}) =>
      PlanGrouping.build(
        plan: plan,
        caseTitle: PlanFixture.caseTitle,
        facts: facts ?? PlanFixture.caseEntity().facts,
        catalog: PlanFixture.catalog,
        resolver: resolver,
        today: PlanFixture.today,
        bank: bank,
      );

  group('Вид срока (D74)', () {
    final date = DateTime(2026, 10, 12);

    test('wait с датой — «ОТВЕТ ДО»', () {
      expect(
        PlanGrouping.badgeOf(StepKind.wait, date),
        PlanDeadlineBadge.reply,
      );
    });

    test('другой вид с датой — «ПОДАТЬ ДО», и незнакомый тоже', () {
      for (final kind in [
        StepKind.action,
        StepKind.document,
        StepKind.check,
        StepKind.unknown,
      ]) {
        expect(PlanGrouping.badgeOf(kind, date), PlanDeadlineBadge.submit);
      }
    });

    test('без точки отсчёта — без бейджа, срок строкой', () {
      for (final kind in StepKind.values) {
        expect(PlanGrouping.badgeOf(kind, null), PlanDeadlineBadge.none);
      }
    });

    test('шаг блока с подачей — «ПОДАТЬ ДО» с датой, это ближайший срок', () {
      final data = build(PlanFixture.withStepDetails());
      final step = data.allSteps.first;

      expect(step.dueDate, DateTime(2026, 10, 12));
      expect(step.deadlineBadge, PlanDeadlineBadge.submit);
      expect(data.nearestDeadline, DateTime(2026, 10, 12));
    });
  });

  group('Поданный шаг (ревью AG-0038)', () {
    const deadline = Deadline(
      kind: DeadlineKind.workingDays,
      value: 16,
      from: DeadlineFrom.delivery,
      submissionTemplateId: 'req_ip_status_info',
    );
    // Подано и вручено после дня плана (19.09) — ПОДАНО у строки, срок
    // считается от вручения 22.09.
    final facts = Facts(
      submissions: [
        Submission(
          templateId: 'req_ip_status_info',
          submittedAt: DateTime(2026, 9, 22),
          deliveredAt: DateTime(2026, 9, 22),
          channel: SubmissionChannel.inPerson,
        ),
      ],
    );

    PlanScreenData withSteps(List<PlanStep> steps) =>
        build(PlanFixture.withDocuments(steps: steps), facts: facts);

    test('все документы поданы — без бейджа, дата остаётся, не ближайший', () {
      final data = withSteps([
        PlanFixture.step(
          n: 1,
          kind: StepKind.document,
          documents: const ['req_ip_status_info'],
          deadline: deadline,
        ),
      ]);
      final step = data.allSteps.single;

      expect(step.isSubmitted, isTrue);
      expect(step.deadlineBadge, PlanDeadlineBadge.none);
      expect(step.dueDate, isNotNull);
      expect(data.nearestDeadline, isNull);
    });

    test('подана часть документов — «ПОДАТЬ ДО» остаётся', () {
      final data = withSteps([
        PlanFixture.step(
          n: 1,
          kind: StepKind.document,
          documents: const [
            'req_ip_status_info',
            'pet_property_financial_check',
          ],
          deadline: deadline,
        ),
      ]);
      final step = data.allSteps.single;

      expect(step.isSubmitted, isFalse);
      expect(step.deadlineBadge, PlanDeadlineBadge.submit);
      expect(data.nearestDeadline, step.dueDate);
    });

    test('шаг без документов — признака «подано» нет', () {
      final step = withSteps([
        PlanFixture.step(n: 1, kind: StepKind.wait, deadline: deadline),
      ]).allSteps.single;

      expect(step.isSubmitted, isFalse);
      expect(step.deadlineBadge, PlanDeadlineBadge.reply);
    });
  });

  group('Содержимое шага', () {
    final step = build(
      PlanFixture.withStepDetails(),
      bank: PlanFixture.blockBank,
    ).allSteps[1];

    test('плашки по коду в порядке модели; незнакомый код — справка', () {
      expect(step.notes, const [
        PlanStepNote(
          kind: PlanStepNoteKind.lawyer,
          text: 'Оба пути — через суд.',
        ),
        PlanStepNote(
          kind: PlanStepNoteKind.stateFee,
          text: 'Госпошлина — 3 000 ₽.',
        ),
        PlanStepNote(
          kind: PlanStepNoteKind.other,
          text: 'Срок давности — 3 года.',
        ),
      ]);
    });

    test('сайты — без unknown', () {
      expect(step.links, [StepLink.penaltyCalc]);
    });

    test('варианты «или» — документы только из каталога, со статусом', () {
      expect(step.alternatives.map((a) => a.title), [
        'Административный иск',
        'Иск в твёрдой сумме',
      ]);
      expect(step.alternatives.first.documents, const [
        PlanDocumentItem(
          templateId: 'req_ip_status_info',
          title: 'Заявление о ходе производства',
          status: PlanDocumentStatus.ready,
        ),
      ]);
      expect(step.alternatives.last.documents, isEmpty);
    });

    test('чек-лист — пункты клиента из банка', () {
      expect(step.checklist, ['Расчёт неустойки', 'Копия решения суда']);
    });

    test('прежняя версия — документы вариантов без статусов (D72)', () {
      final archived = PlanGrouping.build(
        plan: PlanFixture.withStepDetails(),
        caseTitle: PlanFixture.caseTitle,
        facts: PlanFixture.caseEntity().facts,
        catalog: PlanFixture.catalog,
        resolver: resolver,
        today: PlanFixture.today,
        archive: const PlanVersionArchive(version: 4),
      );

      expect(
        archived.allSteps[1].alternatives.first.documents.single.status,
        PlanDocumentStatus.archived,
      );
      expect(archived.allSteps.first.deadlineBadge, PlanDeadlineBadge.none);
    });
  });

  group('PlanBlocks.checklistOf', () {
    PlanStep stepWith(String? checklistId, {String? blockId}) =>
        PlanFixture.step(n: 1, checklistId: checklistId, blockId: blockId);

    test('id из чужого блока — тоже находится', () {
      expect(
        PlanBlocks.checklistOf(
          stepWith('penalty_docs', blockId: 'search'),
          PlanFixture.blockBank,
        ),
        hasLength(2),
      );
    });

    test('id нет в банке, нет id, нет банка — пусто, без падения', () {
      expect(
        PlanBlocks.checklistOf(stepWith('ghost'), PlanFixture.blockBank),
        isEmpty,
      );
      expect(
        PlanBlocks.checklistOf(stepWith(null), PlanFixture.blockBank),
        isEmpty,
      );
      expect(PlanBlocks.checklistOf(stepWith('penalty_docs'), null), isEmpty);
    });
  });
}
