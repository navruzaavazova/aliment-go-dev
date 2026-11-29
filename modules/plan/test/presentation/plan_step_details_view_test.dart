import 'package:alimony_core/alimony_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plan/domain/entities/plan_screen_data.dart';
import 'package:plan/domain/entities/plan_target.dart';
import 'package:ui_kit/ui_kit.dart';

import '../support/plan_fixture.dart';
import '../support/plan_harness.dart';

/// S8: шаг спецблока изнутри и «Действий не требуется» (D74, AG-0038).
void main() {
  late PlanHarness harness;

  setUp(() async => harness = await PlanHarness.setUp());

  group('Шаг спецблока', () {
    setUp(
      () => harness.whenOutcome(
        PlanHarness.ready(
          PlanFixture.withStepDetails(),
          bank: PlanFixture.blockBank,
        ),
      ),
    );

    Future<void> pump(WidgetTester tester) =>
        harness.pump(tester, surfaceSize: const Size(402, 2400));

    testWidgets('срок взыскателя — «ПОДАТЬ ДО», строки срока под телом нет', (
      tester,
    ) async {
      await pump(tester);

      expect(find.text('ПОДАТЬ ДО 12 ОКТЯБРЯ'), findsOneWidget);
      expect(find.byType(WaitBadge), findsNothing);
      // Срок назван в бейдже; шапка раздела — своя подпись (AG-0044).
      expect(
        find.descendant(
          of: find.byType(StepCard),
          matching: find.textContaining('до 12 октября'),
        ),
        findsNothing,
      );
      expect(find.text('1 шаг · подать до 12 октября'), findsOneWidget);
    });

    testWidgets('плашки: юрист с «Обратиться к юристу», госпошлина, справка', (
      tester,
    ) async {
      await pump(tester);

      expect(find.text('Нужна помощь юриста'), findsOneWidget);
      expect(find.text('Оба пути — через суд.'), findsOneWidget);
      expect(find.text('Госпошлина — 3 000 ₽.'), findsOneWidget);
      expect(find.text('Срок давности — 3 года.'), findsOneWidget);

      await tester.ensureVisible(find.byType(LawyerButton));
      await tester.tap(find.byType(LawyerButton));
      await tester.pumpAndSettle();

      expect(find.text('Написать в Telegram'), findsOneWidget);
    });

    testWidgets('чек-лист клиента — только чтение', (tester) async {
      await pump(tester);

      expect(find.text('ЧТО ПРИЛОЖИТЬ'), findsOneWidget);
      expect(find.text('Расчёт неустойки'), findsOneWidget);
      expect(find.byType(AppCheckbox), findsNothing);
    });

    testWidgets('«Открыть сайт» — сайт по id, unknown без кнопки', (
      tester,
    ) async {
      await pump(tester);

      expect(find.byType(SiteButton), findsOneWidget);

      await tester.tap(find.text('Калькулятор неустойки'));
      await tester.pump();

      expect(harness.links.opened, [StepLink.penaltyCalc]);
    });

    testWidgets('«или»: вариант раскрывается — документ ведёт на S9', (
      tester,
    ) async {
      await pump(tester);

      expect(find.text('ИЛИ'), findsOneWidget);
      expect(find.text('Заявление о ходе производства'), findsNothing);

      await tester.tap(find.text('Административный иск'));
      await tester.pumpAndSettle();

      expect(find.text('Оспаривает постановление пристава'), findsOneWidget);

      await tester.tap(find.text('Заявление о ходе производства'));
      await tester.pumpAndSettle();

      expect(harness.router.documents, ['req_ip_status_info']);
    });
  });

  testWidgets('поданный шаг — ПОДАНО без «ПОДАТЬ ДО», срок строкой (ревью)', (
    tester,
  ) async {
    harness.whenOutcome(
      PlanHarness.ready(
        PlanFixture.withDocuments(
          steps: [
            PlanFixture.step(
              n: 1,
              kind: StepKind.document,
              body: '',
              documents: const ['req_ip_status_info'],
              deadline: const Deadline(
                kind: DeadlineKind.workingDays,
                value: 16,
                from: DeadlineFrom.delivery,
                submissionTemplateId: 'req_ip_status_info',
              ),
            ),
          ],
        ),
        facts: Facts(
          submissions: [
            Submission(
              templateId: 'req_ip_status_info',
              submittedAt: DateTime(2026, 9, 22),
              deliveredAt: DateTime(2026, 9, 22),
              channel: SubmissionChannel.inPerson,
            ),
          ],
        ),
      ),
    );
    await harness.pump(tester);

    expect(find.text('ПОДАНО'), findsOneWidget);
    expect(find.byType(SubmitBadge), findsNothing);
    expect(find.textContaining('до 14 октября'), findsOneWidget);
  });

  group('«Действий не требуется» (D74, П9)', () {
    testWidgets('галочка, суть, одна «Ситуация изменилась» → S5', (
      tester,
    ) async {
      harness.whenOutcome(PlanHarness.noAction(PlanFixture.noAction()));
      await harness.pump(tester);

      expect(find.text('Действий не требуется'), findsOneWidget);
      expect(find.text(PlanFixture.noAction().summary), findsOneWidget);
      expect(find.byType(MetricStrip), findsNothing);
      expect(find.byType(StepCard), findsNothing);
      expect(find.byIcon(AlgIcons.add), findsNothing);
      expect(find.text('Скачать все'), findsNothing);
      expect(find.byType(AppButton), findsOneWidget);

      await tester.tap(find.text('Ситуация изменилась'));
      await tester.pump();

      expect(harness.router.situations, [(PlanFixture.caseTitle, null)]);
    });

    testWidgets('«Возбуждено» — «Добавить спецблок» под сутью, шит (D85)', (
      tester,
    ) async {
      harness.whenOutcome(
        PlanHarness.noAction(
          PlanFixture.noAction(),
          facts: PlanFixture.factsWith(EnforcementStatus.active),
          bank: PlanFixture.blockBank,
        ),
      );
      await harness.pump(tester);

      final add = find.widgetWithText(AppButton, 'Добавить спецблок');
      expect(add, findsOneWidget);
      expect(find.text('Добавить другой спецблок'), findsNothing);
      expect(
        tester.getTopLeft(find.text(PlanFixture.noAction().summary)).dy,
        lessThan(tester.getTopLeft(add).dy),
      );
      expect(
        tester.getBottomLeft(add).dy,
        lessThan(tester.getTopLeft(find.text('Ситуация изменилась')).dy),
      );

      await tester.tap(add);
      await tester.pumpAndSettle();

      // Плана с шагами нет — все блоки банка не начаты.
      expect(find.text('Что ещё можно сделать'), findsOneWidget);
      expect(find.byType(BlockRow), findsNWidgets(4));

      await tester.tap(find.text('Неустойка'));
      await tester.pumpAndSettle();

      expect(harness.router.blocks, [('penalty', false)]);
    });

    /// П9 с банком блоков: кнопки «Добавить спецблок» нет (D85).
    Future<void> expectNoAddBlock(
      WidgetTester tester, {
      EnforcementStatus? status = EnforcementStatus.active,
      DateTime? archivedAt,
      PlanVersionArchive? archive,
      PlanTarget target = PlanHarness.target,
    }) async {
      harness.whenOutcome(
        PlanHarness.noAction(
          PlanFixture.noAction(),
          facts: PlanFixture.factsWith(status),
          bank: PlanFixture.blockBank,
          archivedAt: archivedAt,
          archive: archive,
        ),
      );
      await harness.pump(tester, target: target);

      expect(find.text('Действий не требуется'), findsOneWidget);
      expect(find.byIcon(AlgIcons.add), findsNothing);
      expect(find.text('Добавить спецблок'), findsNothing);
    }

    testWidgets('статуса нет — без «Добавить спецблок»', (tester) async {
      await expectNoAddBlock(tester, status: null);
    });

    testWidgets('«Окончено» — без «Добавить спецблок»', (tester) async {
      await expectNoAddBlock(tester, status: EnforcementStatus.closed);
    });

    testWidgets('дело завершено — без «Добавить спецблок»', (tester) async {
      await expectNoAddBlock(tester, archivedAt: DateTime(2026, 10, 2));
    });

    testWidgets('прежняя версия — без «Добавить спецблок»', (tester) async {
      await expectNoAddBlock(
        tester,
        archive: PlanHarness.archive,
        target: PlanHarness.archiveTarget,
      );
    });

    testWidgets('дело завершено — баннер и без кнопки (Д-111)', (tester) async {
      harness.whenOutcome(
        PlanHarness.noAction(
          PlanFixture.noAction(),
          archivedAt: DateTime(2026, 10, 2),
        ),
      );
      await harness.pump(tester);

      expect(find.text('Действий не требуется'), findsOneWidget);
      expect(find.byType(AppButton), findsNothing);
    });

    testWidgets('прежняя версия — шапка архива и «К текущему плану» (D72)', (
      tester,
    ) async {
      harness.whenOutcome(
        PlanHarness.noAction(
          PlanFixture.noAction(),
          archive: PlanHarness.archive,
        ),
      );
      await harness.pump(tester, target: PlanHarness.archiveTarget);

      expect(find.text('Прежний план'), findsOneWidget);
      expect(find.text('Ситуация изменилась'), findsNothing);

      await tester.tap(find.text('К текущему плану'));
      await tester.pump();

      expect(harness.router.currentPlans, ['turn-v2']);
    });

    testWidgets('содержимое короче экрана — не прокручивается (ревью)', (
      tester,
    ) async {
      harness.whenOutcome(PlanHarness.noAction(PlanFixture.noAction()));
      await harness.pump(tester);

      final position = tester
          .state<ScrollableState>(find.byType(Scrollable).first)
          .position;

      expect(position.maxScrollExtent, 0);
    });

    testWidgets('360 × 640 и крупный шрифт — без overflow', (tester) async {
      harness.whenOutcome(PlanHarness.noAction(PlanFixture.noAction()));
      await harness.pump(
        tester,
        surfaceSize: const Size(360, 640),
        textScale: 1.3,
      );

      expect(tester.takeException(), isNull);
    });
  });
}
