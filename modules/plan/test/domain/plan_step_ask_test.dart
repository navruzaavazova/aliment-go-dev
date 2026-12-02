import 'package:alimony_core/alimony_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plan/domain/entities/plan_block_section.dart';
import 'package:plan/domain/entities/plan_screen_data.dart';
import 'package:plan/domain/plan_grouping.dart';
import 'package:reference/reference.dart';

import '../support/plan_fixture.dart';

/// S8 по ответам клиента 27.11 (D89): шаг-отметка, «жаловаться можно с»,
/// подсказки о подаче по адресату и блоку, пояснение к прошедшему сроку иска.
void main() {
  final resolver = DeadlineResolver(WorkingDayCalendar.ru());
  // «Сегодня» — 20.11.2026.
  final today = DateTime(2026, 11, 20);

  final catalog = Catalog(
    version: 'v5',
    items: const [
      CatalogItem(
        id: 'pet_arrest',
        title: 'Заявление об аресте',
        hasTemplate: false,
        addressee: CatalogAddressee.osp,
      ),
      CatalogItem(
        id: 'complaint_arrest_art85_osp',
        title: 'Жалоба по ст. 85 — начальнику ОСП',
        hasTemplate: false,
        addressee: CatalogAddressee.osp,
      ),
      CatalogItem(
        id: 'req_uk_157',
        title: 'Заявление по 157 УК',
        hasTemplate: false,
        addressee: CatalogAddressee.osp,
      ),
      CatalogItem(
        id: 'complaint_uk_art125_court',
        title: 'Жалоба в суд по ст. 125 УПК РФ',
        hasTemplate: false,
        addressee: CatalogAddressee.court,
      ),
      CatalogItem(
        id: 'complaint_prosecutor',
        title: 'Жалоба в прокуратуру',
        hasTemplate: false,
        addressee: CatalogAddressee.prosecutor,
      ),
      CatalogItem(
        id: 'complaint_minjust',
        title: 'Жалоба в Минюст',
        hasTemplate: false,
        addressee: CatalogAddressee.other,
      ),
      CatalogItem(
        id: 'req_open_enforcement',
        title: 'Заявление о возбуждении',
        hasTemplate: false,
        addressee: CatalogAddressee.osp,
      ),
      CatalogItem(
        id: 'complaint_osp_head',
        title: 'Жалоба начальнику ОСП',
        hasTemplate: false,
        addressee: CatalogAddressee.osp,
      ),
      CatalogItem(
        id: 'pet_search',
        title: 'Заявление о розыске',
        hasTemplate: false,
        addressee: CatalogAddressee.osp,
      ),
    ],
  );

  final bank = QuestionBank(
    version: 'v5',
    questions: const [],
    blocks: [
      QuestionBlock(id: 'search', title: 'Розыск', hint: 'Розыск', order: 1),
      QuestionBlock(
        id: 'arrest_sale',
        title: 'Арест и реализация',
        hint: 'Арест',
        order: 2,
        notes: const [
          BlockNote(
            code: 'submit_hint',
            tone: BlockNoteTone.neutral,
            text: 'Подайте почтой 1 классом с описью вложения.',
          ),
          BlockNote(
            code: 'not_expired_yet',
            tone: BlockNoteTone.neutral,
            text: 'Срок ещё не истёк, но подать жалобу можно.',
          ),
        ],
      ),
      QuestionBlock(
        id: 'uk_157',
        title: '157 УК',
        hint: '157 УК',
        order: 6,
        notes: const [
          BlockNote(
            code: 'submit_hint',
            tone: BlockNoteTone.neutral,
            text: 'Срок рассмотрения по УПК РФ — 3 суток.',
          ),
        ],
      ),
    ],
  );

  PlanScreenData build({
    required List<PlanStep> steps,
    Facts facts = const Facts(),
    DeadlineAnchors anchors = const DeadlineAnchors(),
    PlanVersionArchive? archive,
  }) => PlanGrouping.build(
    plan: Plan(
      id: 'plan-1',
      caseId: PlanFixture.caseId,
      turnId: PlanFixture.turnId,
      version: 1,
      createdAt: PlanFixture.createdAt,
      algorithm: PlanAlgorithm.base,
      summary: 'План',
      steps: steps,
      documents: [
        for (final step in steps)
          for (final id in step.documents)
            PlanDocument(templateId: id, required: true),
      ],
    ),
    caseTitle: PlanFixture.caseTitle,
    facts: facts,
    catalog: catalog,
    resolver: resolver,
    today: today,
    bank: bank,
    anchors: anchors,
    archive: archive,
  );

  group('шаг-отметка (ask)', () {
    final check = PlanFixture.step(
      n: 3,
      kind: StepKind.check,
      blockId: 'arrest_sale',
      ask: const ['q12_7'],
    );

    test('шаг блока из банка — кнопка с блоком и вопросами', () {
      final item = build(steps: [check]).allSteps.single;

      expect(
        item.ask,
        const PlanStepAsk(blockId: 'arrest_sale', questionIds: ['q12_7']),
      );
    });

    test('блока нет в банке или нет ask — кнопки нет', () {
      final noBlock = PlanFixture.step(
        n: 1,
        blockId: 'land_plot',
        ask: const ['q21_9'],
      );

      expect(build(steps: [noBlock]).allSteps.single.ask, isNull);
      expect(
        build(steps: [PlanFixture.step(n: 1, blockId: 'arrest_sale')])
            .allSteps
            .single
            .ask,
        isNull,
      );
    });

    test('прежняя версия плана — кнопки нет', () {
      final data = build(
        steps: [check],
        archive: const PlanVersionArchive(version: 1),
      );

      expect(data.allSteps.single.ask, isNull);
    });
  });

  group('«жаловаться можно с» (not_before)', () {
    // Месяц от ареста 15.10 — 16.11 (15.11 — вс); от 01.11 — 01.12.
    const month = Deadline(
      kind: DeadlineKind.months,
      value: 1,
      from: DeadlineFrom.arrestImposed,
    );
    final complaint = PlanFixture.step(
      n: 4,
      kind: StepKind.document,
      blockId: 'arrest_sale',
      documents: const ['complaint_arrest_art85_osp'],
      notBefore: month,
    );
    List<String?> notesOf(PlanScreenData data) => [
      for (final note in data.allSteps.single.notes) note.text,
    ];

    test('дата не прошла — плашка блока первой', () {
      final data = build(
        steps: [complaint],
        anchors: DeadlineAnchors(arrestImposed: DateTime(2026, 11)),
      );

      expect(notesOf(data), ['Срок ещё не истёк, но подать жалобу можно.']);
    });

    test('день срока — плашка ещё есть', () {
      // 20.10 + месяц = 20.11 — сегодня.
      final data = build(
        steps: [complaint],
        anchors: DeadlineAnchors(arrestImposed: DateTime(2026, 10, 20)),
      );

      expect(notesOf(data), hasLength(1));
    });

    test('дата прошла или не посчитана — плашки нет', () {
      expect(
        notesOf(
          build(
            steps: [complaint],
            anchors: DeadlineAnchors(arrestImposed: DateTime(2026, 10, 15)),
          ),
        ),
        isEmpty,
      );
      expect(notesOf(build(steps: [complaint])), isEmpty);
    });

    test('срок шага, бейдж и «ближайший срок» не меняет', () {
      final data = build(
        steps: [complaint],
        anchors: DeadlineAnchors(arrestImposed: DateTime(2026, 11)),
      );

      expect(data.allSteps.single.dueDate, isNull);
      expect(data.allSteps.single.deadlineBadge, PlanDeadlineBadge.none);
      expect(data.nearestDeadline, isNull);
    });

    test('плашки нет в банке блока — нет и плашки, чужая не берётся', () {
      final other = PlanFixture.step(
        n: 1,
        kind: StepKind.document,
        blockId: 'search',
        documents: const ['pet_search'],
        notBefore: month,
      );

      expect(
        notesOf(
          build(
            steps: [other],
            anchors: DeadlineAnchors(arrestImposed: DateTime(2026, 11)),
          ),
        ),
        isEmpty,
      );
    });
  });

  group('подсказки о подаче', () {
    List<List<PlanSubmitHint>> hintsOf(List<PlanStepItem> steps) => [
      for (final step in steps) step.submitHints,
    ];

    test('прокуратура и прочие — без подсказки ОСП', () {
      final data = build(
        steps: [
          PlanFixture.step(
            n: 1,
            kind: StepKind.document,
            documents: const ['complaint_prosecutor'],
          ),
          PlanFixture.step(
            n: 2,
            kind: StepKind.document,
            documents: const ['complaint_minjust'],
          ),
        ],
      );

      expect(hintsOf(data.mainSteps), [<PlanSubmitHint>[], <PlanSubmitHint>[]]);
    });

    test('раздел блока с submit_hint — текст блока, суд — как был', () {
      final data = build(
        steps: [
          PlanFixture.step(
            n: 1,
            kind: StepKind.document,
            blockId: 'uk_157',
            documents: const ['req_uk_157'],
          ),
          PlanFixture.step(
            n: 2,
            kind: StepKind.document,
            blockId: 'uk_157',
            documents: const ['complaint_uk_art125_court'],
          ),
        ],
      );

      expect(hintsOf(data.sections.single.steps), [
        [const PlanSubmitHint.block('Срок рассмотрения по УПК РФ — 3 суток.')],
        [PlanSubmitHint.court],
      ]);
    });

    test('у блока без submit_hint — общая ОСП, чужая не подставляется', () {
      final data = build(
        steps: [
          PlanFixture.step(
            n: 1,
            kind: StepKind.document,
            blockId: 'search',
            documents: const ['pet_search'],
          ),
        ],
      );

      expect(hintsOf(data.sections.single.steps), [
        [PlanSubmitHint.osp],
      ]);
    });

    test('«Не возбуждено»: заявление — 6 дней, жалоба — 13', () {
      final notOpened = PlanFixture.factsWith(EnforcementStatus.notOpened);
      final application = build(
        steps: [
          PlanFixture.step(
            n: 1,
            kind: StepKind.document,
            documents: const ['req_open_enforcement'],
          ),
        ],
        facts: notOpened,
      );
      final complaints = build(
        steps: [
          PlanFixture.step(
            n: 1,
            kind: StepKind.document,
            documents: const ['complaint_osp_head'],
          ),
        ],
        facts: notOpened,
      );

      expect(application.mainSteps.single.submitHints, [
        PlanSubmitHint.ospNotOpened,
      ]);
      expect(complaints.mainSteps.single.submitHints, [PlanSubmitHint.osp]);
    });

    test('подсказка ОСП в группе одна, какого бы варианта ни была', () {
      final data = build(
        steps: [
          PlanFixture.step(
            n: 1,
            kind: StepKind.document,
            documents: const ['req_open_enforcement'],
          ),
          PlanFixture.step(
            n: 2,
            kind: StepKind.document,
            documents: const ['complaint_osp_head'],
          ),
        ],
        facts: PlanFixture.factsWith(EnforcementStatus.notOpened),
      );

      expect(hintsOf(data.mainSteps), [
        [PlanSubmitHint.ospNotOpened],
        <PlanSubmitHint>[],
      ]);
    });
  });
}
