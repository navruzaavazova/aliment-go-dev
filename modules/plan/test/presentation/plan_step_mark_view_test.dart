import 'dart:convert';

import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/case_data.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reference/data/dto/question_bank_response.dart';
import 'package:reference/data/mapper/question_bank_mapper.dart';
import 'package:reference/reference.dart';
import 'package:ui_kit/ui_kit.dart';

import '../support/plan_fixture.dart';
import '../support/plan_harness.dart';
import '../support/spec_files.dart';

/// S8 по 01b AG-0054: шаг-отметка (SPEC §1), «Срок по закону — до …»
/// (§3) и подписи сроков с новыми якорями (§6) — на банке v5.
void main() {
  late PlanHarness harness;

  final bank = QuestionBankResponse.fromJson(
    jsonDecode(specFile('question_bank/v5.json').readAsStringSync())
        as Map<String, dynamic>,
  ).toEntity();
  final today = DateTime(2026, 12, 2);
  const tall = Size(402, 1900);

  Plan arrestPlan() => Plan(
    id: 'plan-1',
    caseId: PlanFixture.caseId,
    turnId: PlanFixture.turnId,
    version: 1,
    createdAt: PlanFixture.createdAt,
    algorithm: PlanAlgorithm.base,
    summary: 'Арест имущества.',
    steps: [
      PlanFixture.step(
        n: 1,
        kind: StepKind.check,
        blockId: 'arrest_sale',
        title: 'Проверьте, что сделал пристав',
        body: 'Отметьте, что сделано: арест, оценка, торги',
        ask: const ['q12_7'],
      ),
      PlanFixture.step(
        n: 2,
        kind: StepKind.document,
        blockId: 'arrest_sale',
        title: 'Подайте жалобу начальнику ОСП',
        body: 'Жалоба на бездействие в непроведении оценки (ст. 85 ФЗ-229)',
        notBefore: const Deadline(
          kind: DeadlineKind.months,
          value: 1,
          from: DeadlineFrom.arrestImposed,
        ),
      ),
      PlanFixture.step(
        n: 3,
        kind: StepKind.document,
        blockId: 'arrest_sale',
        title: 'Оспорьте оценку',
        body: 'Жалоба на постановление об оценке',
        deadline: const Deadline(
          kind: DeadlineKind.workingDays,
          value: 10,
          from: DeadlineFrom.appraisalDone,
        ),
      ),
      PlanFixture.step(
        n: 4,
        kind: StepKind.document,
        blockId: 'arrest_sale',
        title: 'Жалоба на бездействие по ст. 85',
        body: 'Если оценки так и нет',
        deadline: const Deadline(
          kind: DeadlineKind.months,
          value: 1,
          from: DeadlineFrom.arrestImposed,
        ),
      ),
    ],
  );

  const arrested = RawFacts({
    'blocks': {
      'arrest_sale': {
        'arrest_imposed': {'status': 'yes', 'date': '2026-11-14'},
        'appraisal_done': {'status': 'no', 'date': null},
      },
    },
  });

  Finder section(String title) => find.descendant(
    of: find.byType(BlockSection),
    matching: find.text(title),
  );

  Future<void> pumpArrest(
    WidgetTester tester, {
    Plan? plan,
    RawFacts rawFacts = RawFacts.empty,
    DeadlineAnchors anchors = const DeadlineAnchors(),
    DateTime? archivedAt,
  }) async {
    harness.whenOutcome(
      PlanHarness.ready(
        plan ?? arrestPlan(),
        today: today,
        bank: bank,
        rawFacts: rawFacts,
        anchors: anchors,
        archivedAt: archivedAt,
      ),
    );
    await harness.pump(tester, surfaceSize: tall);
    // Раздел со сроком «ПОДАТЬ ДО» раскрыт сразу, без него — свёрнут.
    if (find.text('Проверьте, что сделал пристав').evaluate().isEmpty) {
      await tester.tap(section('Арест и реализация'));
      await tester.pumpAndSettle();
    }
  }

  // Запись со списком внутри сравнивается по ссылке на список.
  List<String> asks() => [
    for (final (blockId, ask) in harness.router.asks)
      '$blockId: ${ask.join(',')}',
  ];

  setUp(() async => harness = await PlanHarness.setUp());

  group('шаг-отметка', () {
    testWidgets('ответов нет — «Отметить» открывает вопросы отметки', (
      tester,
    ) async {
      await pumpArrest(tester);

      expect(find.text('ВЫ ОТМЕТИЛИ'), findsNothing);
      await tester.tap(find.text('Отметить'));
      await tester.pumpAndSettle();

      expect(asks(), ['arrest_sale: q12_7']);
    });

    testWidgets('ответы — «Вы отметили», дата подписью банка, «Изменить»', (
      tester,
    ) async {
      await pumpArrest(tester, rawFacts: arrested);

      expect(find.text('ВЫ ОТМЕТИЛИ'), findsOneWidget);
      expect(find.text('Арест наложен?'), findsOneWidget);
      expect(find.text('Дата наложения ареста: 14.11.2026'), findsOneWidget);
      expect(find.text('Оценка проведена?'), findsOneWidget);
      expect(find.text('Нет'), findsOneWidget);
      expect(find.text('Отметить'), findsNothing);

      await tester.tap(find.text('Изменить отметку'));
      await tester.pumpAndSettle();

      expect(asks(), ['arrest_sale: q12_7']);
    });

    testWidgets('завершённое дело — ответы без кнопки (D70)', (tester) async {
      await pumpArrest(
        tester,
        rawFacts: arrested,
        archivedAt: DateTime(2026, 12),
      );

      expect(find.text('ВЫ ОТМЕТИЛИ'), findsOneWidget);
      expect(find.text('Изменить отметку'), findsNothing);
    });

    testWidgets('завершённое дело без ответов — слота нет', (tester) async {
      await pumpArrest(tester, archivedAt: DateTime(2026, 12));

      expect(find.byType(StepMark), findsNothing);
      expect(find.text('Отметить'), findsNothing);
    });
  });

  group('сроки', () {
    testWidgets('«Срок по закону — до …» первой плашкой, текст клиента', (
      tester,
    ) async {
      await pumpArrest(
        tester,
        rawFacts: arrested,
        anchors: DeadlineAnchors(arrestImposed: DateTime(2026, 11, 14)),
      );

      expect(find.text('Срок по закону — до 14 декабря'), findsOneWidget);
      expect(
        find.text('Срок ещё не истёк, но подать жалобу можно.'),
        findsOneWidget,
      );
      expect(find.byIcon(AlgIcons.hourglassTop), findsOneWidget);
    });

    testWidgets('«с вручения копии», «с получения определения», месяцы 2 и 5', (
      tester,
    ) async {
      PlanStep step(int n, String title, Deadline deadline) => PlanFixture.step(
        n: n,
        kind: StepKind.document,
        blockId: 'arrest_sale',
        title: title,
        deadline: deadline,
      );
      final plan = arrestPlan();

      await pumpArrest(
        tester,
        plan: Plan(
          id: plan.id,
          caseId: plan.caseId,
          turnId: plan.turnId,
          version: plan.version,
          createdAt: plan.createdAt,
          algorithm: plan.algorithm,
          summary: plan.summary,
          steps: [
            ...plan.steps.take(1),
            step(
              2,
              'Жалоба на отказ',
              const Deadline(
                kind: DeadlineKind.calendarDays,
                value: 10,
                from: DeadlineFrom.refusal,
              ),
            ),
            step(
              3,
              'Жалоба в районный суд',
              const Deadline(
                kind: DeadlineKind.calendarDays,
                value: 10,
                from: DeadlineFrom.rulingReceived,
              ),
            ),
            step(
              4,
              'Через два месяца',
              const Deadline(
                kind: DeadlineKind.months,
                value: 2,
                from: DeadlineFrom.arrestImposed,
              ),
            ),
            step(
              5,
              'Через пять месяцев',
              const Deadline(
                kind: DeadlineKind.months,
                value: 5,
                from: DeadlineFrom.arrestImposed,
              ),
            ),
          ],
        ),
      );

      expect(find.textContaining('10 суток с вручения копии'), findsOneWidget);
      expect(
        find.textContaining('10 суток с получения определения'),
        findsOneWidget,
      );
      expect(
        find.textContaining('2 месяца с наложения ареста'),
        findsOneWidget,
      );
      expect(
        find.textContaining('5 месяцев с наложения ареста'),
        findsOneWidget,
      );
    });

    testWidgets('дата без подписи раскрытия в банке — «Дата: …» (ревью)', (
      tester,
    ) async {
      // Банк v5, у q12_7 подписи раскрытия нет.
      final noLabel = QuestionBank(
        version: bank.version,
        questions: [
          for (final question in bank.questions)
            if (question.id == 'q12_7')
              Question(
                id: question.id,
                block: question.block,
                text: question.text,
                type: question.type,
                options: question.options,
                field: question.field,
                followUp: const QuestionFollowUp(
                  onValue: 'yes',
                  kind: QuestionFollowUpKind.date,
                ),
                onDemand: true,
              )
            else
              question,
        ],
        blocks: bank.blocks,
      );
      harness.whenOutcome(
        PlanHarness.ready(
          arrestPlan(),
          today: today,
          bank: noLabel,
          rawFacts: arrested,
        ),
      );
      await harness.pump(tester, surfaceSize: tall);
      if (find.text('Проверьте, что сделал пристав').evaluate().isEmpty) {
        await tester.tap(section('Арест и реализация'));
        await tester.pumpAndSettle();
      }

      expect(find.text('Дата: 14.11.2026'), findsOneWidget);
    });

    testWidgets('дат нет — относительные подписи новых якорей и месяцы', (
      tester,
    ) async {
      await pumpArrest(tester);

      expect(find.textContaining('10 раб. дней с оценки'), findsOneWidget);
      expect(find.textContaining('1 месяц с наложения ареста'), findsOneWidget);
      // `not_before` без даты — ни плашки, ни подписи.
      expect(find.textContaining('Срок по закону'), findsNothing);
    });
  });

  testWidgets('снимок: «Арест» — отметка с ответами, плашка с датой', (
    tester,
  ) async {
    await pumpArrest(
      tester,
      rawFacts: arrested,
      anchors: DeadlineAnchors(arrestImposed: DateTime(2026, 11, 14)),
    );

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/plan_step_mark.png'),
    );
  });
}
