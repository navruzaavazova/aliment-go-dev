import 'package:alimony_core/alimony_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plan/domain/entities/plan_screen_data.dart';
import 'package:plan/domain/entities/submissions_entry.dart';
import 'package:plan/presentation/plan_screen.dart';
import 'package:reference/reference.dart';
import 'package:ui_kit/ui_kit.dart';

import '../support/plan_fixture.dart';
import '../support/plan_harness.dart';

/// Спецблоки на S8 (AG-0037, D74), разделы блоков (AG-0044, SPEC §1–2)
/// и шит блоков за кнопкой «Добавить (другой) спецблок» (AG-0051, D85,
/// SPEC §2–3, §7).
void main() {
  late PlanHarness harness;

  setUp(() async => harness = await PlanHarness.setUp());

  const tall = Size(402, 2600);
  const another = 'Добавить другой спецблок';
  const first = 'Добавить спецблок';

  void whenBlocks({
    Plan? plan,
    EnforcementStatus status = EnforcementStatus.active,
    DateTime? archivedAt,
    PlanVersionArchive? archive,
    QuestionBank? bank,
    bool withBank = true,
    SubmissionsEntry? submissionsEntry,
  }) => harness.whenOutcome(
    PlanHarness.ready(
      plan ?? PlanFixture.withBlocks(),
      facts: PlanFixture.factsWith(status),
      archivedAt: archivedAt,
      archive: archive,
      bank: withBank ? bank ?? PlanFixture.blockBank : null,
      submissionsEntry: submissionsEntry,
    ),
  );

  Finder sectionTitle(String title) => find.descendant(
    of: find.byType(BlockSection),
    matching: find.text(title),
  );

  Finder addButton(String label) => find.widgetWithText(AppButton, label);

  Future<void> openSheet(WidgetTester tester, String label) async {
    final button = addButton(label);
    await tester.ensureVisible(button);
    await tester.pump();
    await tester.tap(button);
    await tester.pumpAndSettle();
  }

  group('кнопка шита (SPEC §1–2)', () {
    testWidgets(
      'списка в ленте нет; кнопка — после разделов, перед «Мои подачи»',
      (tester) async {
        whenBlocks(
          submissionsEntry: const SubmissionsEntry(
            overdueCount: 0,
            waitingCount: 1,
          ),
        );

        await harness.pump(tester, surfaceSize: tall);

        expect(find.text('Что ещё можно сделать'), findsNothing);
        expect(find.textContaining('ЧТО ЕЩЁ'), findsNothing);
        expect(find.byType(BlockRow), findsNothing);
        final lastSection = tester.getBottomLeft(
          find.byType(BlockSection).last,
        );
        final button = tester.getTopLeft(addButton(another));
        final submissions = tester.getTopLeft(find.byType(SectionLinkCard));
        expect(lastSection.dy, lessThan(button.dy));
        expect(button.dy, lessThan(submissions.dy));
      },
    );

    testWidgets('есть разделы — «Добавить другой спецблок»', (tester) async {
      whenBlocks();

      await harness.pump(tester, surfaceSize: tall);

      expect(addButton(another), findsOneWidget);
      expect(addButton(first), findsNothing);
      expect(
        tester.widget<AppButton>(addButton(another)),
        isA<AppButton>()
            .having(
              (button) => button.variant,
              'variant',
              ButtonVariant.secondary,
            )
            .having((button) => button.size, 'size', ButtonSize.md50)
            .having((button) => button.leading, 'leading', AlgIcons.add),
      );
    });

    testWidgets('разделов нет — «Добавить спецблок» после основных шагов', (
      tester,
    ) async {
      whenBlocks(plan: PlanFixture.withDocuments());

      await harness.pump(tester, surfaceSize: tall);

      expect(find.byType(BlockSection), findsNothing);
      expect(addButton(first), findsOneWidget);
      expect(addButton(another), findsNothing);
      expect(
        tester.getBottomLeft(find.byType(StepCard).last).dy,
        lessThan(tester.getTopLeft(addButton(first)).dy),
      );
    });

    testWidgets('«Не возбуждено» — кнопки нет, разделы на месте', (
      tester,
    ) async {
      whenBlocks(status: EnforcementStatus.notOpened);

      await harness.pump(tester, surfaceSize: tall);

      expect(find.byIcon(AlgIcons.add), findsNothing);
      expect(find.byType(BlockSection), findsNWidgets(2));
    });

    testWidgets('«Окончено» — кнопки нет, разделы на месте', (tester) async {
      whenBlocks(status: EnforcementStatus.closed);

      await harness.pump(tester, surfaceSize: tall);

      expect(find.byIcon(AlgIcons.add), findsNothing);
      expect(find.byType(BlockSection), findsNWidgets(2));
    });

    testWidgets('дело завершено — ни кнопки, ни перехода', (tester) async {
      whenBlocks(archivedAt: DateTime(2026, 10));

      await harness.pump(tester, surfaceSize: tall);
      await tester.tap(sectionTitle('5.35.1 КоАП'));
      await tester.pumpAndSettle();

      expect(find.byIcon(AlgIcons.add), findsNothing);
      expect(find.text('Можно заявлять по 157 УК'), findsOneWidget);
      expect(find.text('Перейти к блоку «157 УК»'), findsNothing);
    });

    testWidgets('S8 в архиве — кнопки нет, разделы на месте', (tester) async {
      whenBlocks(archive: PlanHarness.archive);

      await harness.pump(
        tester,
        target: PlanHarness.archiveTarget,
        surfaceSize: tall,
      );

      expect(find.text('Прежний план'), findsOneWidget);
      expect(find.byIcon(AlgIcons.add), findsNothing);
      expect(find.byType(BlockSection), findsNWidgets(2));
    });

    testWidgets('все блоки банка в плане — кнопки нет', (tester) async {
      final bank = PlanFixture.blockBank;
      whenBlocks(
        plan: Plan(
          id: 'plan-all',
          caseId: PlanFixture.caseId,
          turnId: PlanFixture.turnId,
          version: 1,
          createdAt: PlanFixture.createdAt,
          algorithm: PlanAlgorithm.base,
          summary: 'Все блоки в плане.',
          steps: [
            for (final (index, block) in bank.blocks.indexed)
              PlanFixture.step(
                n: index + 1,
                title: 'Шаг ${block.title}',
                blockId: block.id,
              ),
          ],
        ),
      );

      await harness.pump(tester, surfaceSize: tall);

      expect(find.byType(BlockSection), findsNWidgets(bank.blocks.length));
      expect(find.byIcon(AlgIcons.add), findsNothing);
    });

    testWidgets('банк не загрузился — кнопки нет, ошибки нет', (tester) async {
      whenBlocks(withBank: false);

      await harness.pump(tester, surfaceSize: tall);

      expect(find.text('Базовые ходатайства'), findsOneWidget);
      expect(find.byType(BlockSection), findsNothing);
      expect(find.byIcon(AlgIcons.add), findsNothing);
    });
  });

  group('шит «Что ещё можно сделать» (SPEC §3)', () {
    testWidgets('заголовок; не начатые → закрытые, без блоков «в плане»', (
      tester,
    ) async {
      whenBlocks();
      await harness.pump(tester, surfaceSize: tall);

      await openSheet(tester, another);

      expect(find.byType(BlockSheet<String>), findsOneWidget);
      expect(find.text('Что ещё можно сделать'), findsOneWidget);
      expect(
        tester
            .widgetList<BlockRow>(find.byType(BlockRow))
            .map((row) => (row.title, row.subtitle, row.state)),
        [
          ('Неустойка', 'Взыскать неустойку', BlockRowState.notStarted),
          ('157 УК', null, BlockRowState.closed),
        ],
      );
      expect(find.text('Пройти заново'), findsOneWidget);
    });

    testWidgets('не начатый — S7 блока; закрытый — «Пройти заново»', (
      tester,
    ) async {
      whenBlocks();
      await harness.pump(tester, surfaceSize: tall);

      await openSheet(tester, another);
      await tester.tap(find.text('Неустойка'));
      await tester.pumpAndSettle();

      expect(find.byType(BlockSheet<String>), findsNothing);
      expect(harness.router.blocks, [('penalty', false)]);

      await openSheet(tester, another);
      await tester.tap(find.text('Пройти заново'));
      await tester.pumpAndSettle();

      expect(harness.router.blocks, [('penalty', false), ('uk_157', true)]);
    });

    testWidgets('крестик — закрыть без действия', (tester) async {
      whenBlocks();
      await harness.pump(tester, surfaceSize: tall);

      await openSheet(tester, another);
      await tester.tap(find.bySemanticsLabel('Закрыть'));
      await tester.pumpAndSettle();

      expect(find.byType(BlockSheet<String>), findsNothing);
      expect(harness.router.blocks, isEmpty);
    });
  });

  testWidgets('разделы — по первому шагу блока, своя нумерация 1…N', (
    tester,
  ) async {
    whenBlocks();

    await harness.pump(tester, surfaceSize: tall);

    expect(find.byType(BlockSection), findsNWidgets(2));
    expect(
      tester.getTopLeft(sectionTitle('Розыск')).dy,
      lessThan(tester.getTopLeft(sectionTitle('5.35.1 КоАП')).dy),
    );
    // Шаги без документов — свёрнуты, подпись — число шагов.
    expect(find.text('2 шага'), findsOneWidget);
    expect(find.text('1 шаг'), findsOneWidget);
    expect(find.text('Заявление о розыске'), findsNothing);

    await tester.tap(sectionTitle('Розыск'));
    await tester.pumpAndSettle();

    final numbers = tester
        .widgetList<StepCard>(
          find.descendant(
            of: find.byType(BlockSection).first,
            matching: find.byType(StepCard),
          ),
        )
        .map((card) => (card.number, card.title));
    expect(numbers, [(1, 'Заявление о розыске'), (2, 'Проверьте розыск')]);
  });

  testWidgets('«Перейти к блоку» в разделе — вопросы закрытого блока', (
    tester,
  ) async {
    whenBlocks();

    await harness.pump(tester, surfaceSize: tall);
    await tester.tap(sectionTitle('5.35.1 КоАП'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Перейти к блоку «157 УК»'));
    await tester.pumpAndSettle();

    expect(harness.router.blocks, [('uk_157', true)]);
  });

  testWidgets('«Перейти к блоку» в блок в плане — раздел раскрыт и прокручен', (
    tester,
  ) async {
    whenBlocks(plan: PlanFixture.withBlocks(mainGoToBlock: 'search'));

    await harness.pump(tester);
    await tester.ensureVisible(find.text('Перейти к блоку «Розыск»'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Перейти к блоку «Розыск»'));
    await tester.pumpAndSettle();

    expect(find.text('Заявление о розыске'), findsOneWidget);
    final header = tester.getTopLeft(sectionTitle('Розыск')).dy;
    final top = tester.getTopLeft(find.byType(SingleChildScrollView)).dy;
    final position = tester
        .state<ScrollableState>(find.byType(Scrollable).first)
        .position;
    // Шапка раздела — у верха области прокрутки, под шапкой экрана; план
    // короче — прокручен до конца, шапка видна.
    expect(
      header - top < 60 || position.pixels == position.maxScrollExtent,
      isTrue,
    );
    expect(position.pixels, greaterThan(0));
    expect(header, greaterThanOrEqualTo(top));
    expect(harness.router.blocks, isEmpty);
  });

  testWidgets(
    'раздел раскрыт — «Перейти к блоку» без лишнего касания (ревью)',
    (tester) async {
      whenBlocks(plan: PlanFixture.withBlocks(mainGoToBlock: 'search'));
      await harness.pump(tester);
      final target = find.text('Перейти к блоку «Розыск»');

      await tester.ensureVisible(sectionTitle('Розыск'));
      await tester.pumpAndSettle();
      await tester.tap(sectionTitle('Розыск'));
      await tester.pumpAndSettle();
      expect(find.text('Заявление о розыске'), findsOneWidget);
      // Цель — у нижнего края: раздел ниже, прокрутке есть куда идти.
      await Scrollable.ensureVisible(tester.element(target), alignment: 1);
      await tester.pumpAndSettle();
      final before = tester
          .state<ScrollableState>(find.byType(Scrollable).first)
          .position
          .pixels;

      await tester.tap(target);
      // Команда идёт через поток — микрозадачи без кадра. Раздел уже
      // раскрыт, блок не эмитит: кадр для прокрутки экран просит сам.
      await tester.idle();

      expect(tester.binding.hasScheduledFrame, isTrue);
      await tester.pumpAndSettle();
      final position = tester
          .state<ScrollableState>(find.byType(Scrollable).first)
          .position;
      expect(position.pixels, greaterThan(before));
      final header = tester.getTopLeft(sectionTitle('Розыск')).dy;
      final top = tester.getTopLeft(find.byType(SingleChildScrollView)).dy;
      expect(
        header - top < 60 || position.pixels == position.maxScrollExtent,
        isTrue,
      );
      expect(header, greaterThanOrEqualTo(top));
      expect(find.text('Заявление о розыске'), findsOneWidget);
      expect(harness.router.blocks, isEmpty);
    },
  );

  testWidgets('снимок: разделы и кнопка вместо списка (светлая тема, D48)', (
    tester,
  ) async {
    whenBlocks();

    await harness.pump(tester, surfaceSize: tall);

    await expectLater(
      find.byType(PlanScreen),
      matchesGoldenFile('goldens/plan_blocks.png'),
    );
  });

  testWidgets('снимок: шит «Что ещё можно сделать» (светлая тема, D48)', (
    tester,
  ) async {
    whenBlocks();
    await harness.pump(tester);

    await openSheet(tester, another);

    // Шит — в корневом Overlay, над экраном: снимается всё приложение.
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/plan_blocks_sheet.png'),
    );
  });
}
