import 'dart:async';

import 'package:alimony_core/alimony_core.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:plan/domain/entities/download_all_outcome.dart';
import 'package:plan/presentation/plan_screen.dart';
import 'package:ui_kit/ui_kit.dart';

import '../support/plan_fixture.dart';
import '../support/plan_harness.dart';

/// Снимки S8 — только светлая тема (D48), корпус макета 402 × 874; план
/// длиннее экрана снимается выше — видна вся лента до липкой панели.
/// Тексты стопа и алгоритмов — черновики (⏳ Q38, Q39): принимать тексты
/// по этим снимкам нельзя.
void main() {
  late PlanHarness harness;

  setUp(() async => harness = await PlanHarness.setUp());

  Future<void> expectGolden(String name) => expectLater(
    find.byType(PlanScreen),
    matchesGoldenFile('goldens/plan_$name.png'),
  );

  /// Удвоенная длина строк — проверка переносов (SPEC AG-0015, DoD).
  Plan doubled() {
    final plan = PlanFixture.withDocuments();
    String twice(String text) => '$text $text';

    return Plan(
      id: plan.id,
      caseId: plan.caseId,
      turnId: plan.turnId,
      version: plan.version,
      createdAt: plan.createdAt,
      algorithm: plan.algorithm,
      summary: twice(plan.summary),
      missingFields: plan.missingFields,
      warnings: [
        for (final warning in plan.warnings)
          PlanWarning(code: warning.code, text: twice(warning.text)),
      ],
      assumptions: [for (final text in plan.assumptions) twice(text)],
      steps: [
        for (final step in plan.steps)
          PlanStep(
            n: step.n,
            kind: step.kind,
            phase: step.phase,
            title: twice(step.title),
            body: twice(step.body),
            documents: step.documents,
            condition: step.condition,
            deadline: step.deadline,
          ),
      ],
      documents: plan.documents,
    );
  }

  testWidgets('S8 — план с документами', (tester) async {
    harness.whenOutcome(PlanHarness.ready(PlanFixture.withDocuments()));

    await harness.pump(tester, surfaceSize: const Size(402, 1500));

    await expectGolden('ready');
  });

  testWidgets('S8 — скачивается документ: спиннер в строке (AG-0017)', (
    tester,
  ) async {
    harness.whenOutcome(PlanHarness.ready(PlanFixture.withDocuments()));
    final pending = Completer<Result<AppFailure, DocumentDownloadOutcome>>();
    when(() => harness.downloadDocument(any()))
        .thenAnswer((_) => pending.future);

    await harness.pump(tester, surfaceSize: const Size(402, 1500));
    await tester.tap(find.byIcon(AlgIcons.download).first);
    await tester.pump();

    await expectGolden('downloading_document');
    pending.complete(const Result.success(DocumentDownloadOutcome.cancelled));
    await tester.pump();
  });

  testWidgets('S8 — sheet «Готово N из M» (AG-0017)', (tester) async {
    harness.whenOutcome(PlanHarness.ready(PlanFixture.withDocuments()));

    await harness.pump(tester);
    await tester.tap(find.text('Скачать все'));
    await tester.pumpAndSettle();

    // Sheet — в корневом Overlay, над экраном: снимается всё приложение.
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/plan_incomplete_sheet.png'),
    );
  });

  testWidgets('S8 — собирается архив: «Скачать все» в loading (AG-0017)', (
    tester,
  ) async {
    harness.whenOutcome(PlanHarness.ready(PlanFixture.withDocuments()));
    final pending = Completer<Result<AppFailure, DownloadAllOutcome>>();
    when(() => harness.downloadPlanDocuments(any()))
        .thenAnswer((_) => pending.future);

    await harness.pump(tester);
    await tester.tap(find.text('Скачать все'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Скачать готовые'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    await expectGolden('downloading_all');
    pending.complete(const Result.success(DownloadAllCancelled()));
    await tester.pump();
  });

  testWidgets('S8-wait — план без документов', (tester) async {
    harness.whenOutcome(PlanHarness.ready(PlanFixture.waiting()));

    await harness.pump(tester);

    await expectGolden('wait');
  });

  testWidgets('S8 — план устарел: плашка с «Обновить план» (D73)', (
    tester,
  ) async {
    harness.whenOutcome(
      PlanHarness.ready(
        PlanFixture.withDocuments(),
        staleSince: DateTime(2026, 9, 25, 12),
      ),
    );

    await harness.pump(tester, surfaceSize: const Size(402, 1600));

    await expectGolden('stale');
  });

  testWidgets('S8-stop — нужен юрист', (tester) async {
    harness.whenOutcome(PlanHarness.stop(StopReason.abroad));

    await harness.pump(tester);

    await expectGolden('stop');
  });

  testWidgets('S8 завершённого дела — только чтение (AG-0031, s8-closed)', (
    tester,
  ) async {
    harness.whenOutcome(
      PlanHarness.ready(
        PlanFixture.withDocuments(),
        archivedAt: DateTime(2026, 8, 12),
      ),
    );

    await harness.pump(tester, surfaceSize: const Size(402, 1500));

    expect(
      find.text(
        'Дело завершено 12 августа. Сроки не считаем, напоминаний нет.',
      ),
      findsOneWidget,
    );
    expect(find.text('Ситуация изменилась'), findsNothing);
    expect(find.text('Это не так'), findsNothing);
    expect(find.text('Скачать все'), findsOneWidget);
    await expectGolden('closed');
  });

  testWidgets('S8-stop завершённого дела — без «Изменить ответ»', (
    tester,
  ) async {
    harness.whenOutcome(
      PlanHarness.stop(StopReason.abroad, archivedAt: DateTime(2026, 8, 12)),
    );

    await harness.pump(tester);

    expect(find.text('Изменить ответ'), findsNothing);
  });

  testWidgets('S8 — 360 × 640, удвоенные строки', (tester) async {
    harness.whenOutcome(PlanHarness.ready(doubled()));

    await harness.pump(tester, surfaceSize: const Size(360, 640));

    await expectGolden('narrow_doubled');
  });

  testWidgets('S8-stop — 360 × 640', (tester) async {
    harness.whenOutcome(PlanHarness.stop(StopReason.abroad));

    await harness.pump(tester, surfaceSize: const Size(360, 640));

    await expectGolden('stop_narrow');
  });

  testWidgets('ошибка загрузки', (tester) async {
    harness.whenFailure(const NoConnectionFailure());

    await harness.pump(tester);

    await expectGolden('error');
  });

  testWidgets('S8 в архиве — прежняя версия, только чтение (D72)', (
    tester,
  ) async {
    harness.whenOutcome(
      PlanHarness.ready(
        PlanFixture.withDocuments(),
        archive: PlanHarness.archive,
      ),
    );
    await harness.pump(
      tester,
      target: PlanHarness.archiveTarget,
      surfaceSize: const Size(402, 1500),
    );

    await expectGolden('archive');
  });

  testWidgets('S8 — справка клиента в шаге: инструкция, шит, SiteRow, '
      'плашки банка (AG-0047)', (tester) async {
    harness.whenOutcome(
      PlanHarness.ready(PlanFixture.withStepHelp(), bank: PlanFixture.helpBank),
    );

    await harness.pump(tester, surfaceSize: const Size(402, 2300));
    // Без документов разделы свёрнуты (AG-0044) — раскрываем, снизу вверх.
    for (final title in <String>[
      'Административный иск',
      'Расчёт задолженности',
      'Арест и реализация',
    ]) {
      await tester.tap(find.text(title));
      await tester.pumpAndSettle();
    }

    await expectGolden('step_help');
  });

  testWidgets('S8 — шаг спецблока изнутри: «Подать до», плашки, «или» (D74)', (
    tester,
  ) async {
    harness.whenOutcome(
      PlanHarness.ready(
        PlanFixture.withStepDetails(),
        bank: PlanFixture.blockBank,
      ),
    );

    await harness.pump(tester, surfaceSize: const Size(402, 1500));

    await expectGolden('step_details');
  });

  group('разделы блоков и подсказки о подаче (AG-0044)', () {
    const tall = Size(402, 2200);

    testWidgets('один раздел раскрыт, другой свёрнут; ОСП и суд', (
      tester,
    ) async {
      harness.whenOutcome(
        PlanHarness.ready(
          PlanFixture.withSections(),
          facts: PlanFixture.factsWithDelivery(),
          bank: PlanFixture.blockBank,
        ),
      );

      await harness.pump(tester, surfaceSize: tall);

      await expectGolden('sections');
    });

    testWidgets('срок подачи прошёл — подпись и граница в ошибке', (
      tester,
    ) async {
      harness.whenOutcome(
        PlanHarness.ready(
          PlanFixture.withSections(),
          facts: PlanFixture.factsWithDelivery(),
          bank: PlanFixture.blockBank,
          today: DateTime(2026, 10, 20),
        ),
      );

      await harness.pump(tester, surfaceSize: tall);

      await expectGolden('sections_overdue');
    });

    testWidgets('архив — все разделы раскрыты, подпись без срока', (
      tester,
    ) async {
      harness.whenOutcome(
        PlanHarness.ready(
          PlanFixture.withSections(),
          facts: PlanFixture.factsWithDelivery(),
          bank: PlanFixture.blockBank,
          archive: PlanHarness.archive,
        ),
      );

      await harness.pump(
        tester,
        target: PlanHarness.archiveTarget,
        surfaceSize: tall,
      );

      await expectGolden('sections_archive');
    });
  });

  testWidgets('S8 — «Действий не требуется» (D74, П9)', (tester) async {
    harness.whenOutcome(PlanHarness.noAction(PlanFixture.noAction()));

    await harness.pump(tester);

    await expectGolden('no_action');
  });
}
