import 'package:alimony_core/alimony_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plan/presentation/plan_screen.dart';
import 'package:ui_kit/ui_kit.dart';

import '../support/plan_fixture.dart';
import '../support/plan_harness.dart';

/// Спецблоки на S8 (AG-0037, D74, макет AG-0035 П1, П4) и разделы блоков
/// (AG-0044, SPEC §1–2).
void main() {
  late PlanHarness harness;

  setUp(() async => harness = await PlanHarness.setUp());

  const tall = Size(402, 2600);

  void whenBlocks({
    EnforcementStatus status = EnforcementStatus.active,
    DateTime? archivedAt,
  }) => harness.whenOutcome(
    PlanHarness.ready(
      PlanFixture.withBlocks(),
      facts: PlanFixture.factsWith(status),
      archivedAt: archivedAt,
      bank: PlanFixture.blockBank,
    ),
  );

  Finder sectionTitle(String title) => find.descendant(
    of: find.byType(BlockSection),
    matching: find.text(title),
  );

  testWidgets(
    '«Что ещё можно сделать» — под основными шагами, перед разделами',
    (tester) async {
      whenBlocks();

      await harness.pump(tester, surfaceSize: tall);

      expect(find.text('ЧТО ЕЩЁ МОЖНО СДЕЛАТЬ · 4'), findsOneWidget);
      // «Розыск» и «5.35.1 КоАП» в плане — «Раздел ниже» (AG-0044).
      expect(find.text('Раздел ниже'), findsNWidgets(2));
      expect(find.text('Взыскать неустойку'), findsOneWidget);
      // Основные — шаг 1 и шаг блока вне банка.
      final steps = tester.getTopLeft(find.text('ШАГИ · 2')).dy;
      final blocks = tester
          .getTopLeft(find.text('ЧТО ЕЩЁ МОЖНО СДЕЛАТЬ · 4'))
          .dy;
      final sections = tester.getTopLeft(sectionTitle('Розыск')).dy;
      expect(steps, lessThan(blocks));
      expect(blocks, lessThan(sections));
    },
  );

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

  testWidgets('«не начат» и «закрыт» — вопросы блока, «Пройти заново»', (
    tester,
  ) async {
    whenBlocks();

    await harness.pump(tester, surfaceSize: tall);
    await tester.tap(find.text('Неустойка'));
    await tester.tap(find.text('Пройти заново'));
    await tester.pumpAndSettle();

    expect(harness.router.blocks, [('penalty', false), ('uk_157', true)]);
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

  testWidgets('«Раздел ниже» — раздел раскрыт и прокручен к шапке', (
    tester,
  ) async {
    whenBlocks();

    await harness.pump(tester);
    final row = find.ancestor(
      of: find.text('Раздел ниже').first,
      matching: find.byType(BlockRow),
    );
    await tester.ensureVisible(row);
    await tester.pumpAndSettle();
    await tester.tap(row);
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

  group('раздел уже раскрыт — прокрутка без лишнего касания (ревью)', () {
    /// Тап по [target] у раскрытого раздела «Розыск»: блок не эмитит, кадр
    /// для прокрутки экран должен запросить сам — иначе она ждёт касания.
    Future<void> tapAndExpectScroll(WidgetTester tester, Finder target) async {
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
      // Команда идёт через поток — микрозадачи без кадра.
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
    }

    testWidgets('«Раздел ниже»', (tester) async {
      whenBlocks();
      await harness.pump(tester);

      await tapAndExpectScroll(
        tester,
        find.ancestor(
          of: find.text('Раздел ниже').first,
          matching: find.byType(BlockRow),
        ),
      );
    });

    testWidgets('«Перейти к блоку» в блок, стоящий в плане', (tester) async {
      harness.whenOutcome(
        PlanHarness.ready(
          PlanFixture.withBlocks(mainGoToBlock: 'search'),
          facts: PlanFixture.factsWith(EnforcementStatus.active),
          bank: PlanFixture.blockBank,
        ),
      );
      await harness.pump(tester);

      await tapAndExpectScroll(tester, find.text('Перейти к блоку «Розыск»'));
      expect(harness.router.blocks, isEmpty);
    });
  });

  testWidgets('«Не возбуждено» — списка нет, разделы на месте', (tester) async {
    whenBlocks(status: EnforcementStatus.notOpened);

    await harness.pump(tester, surfaceSize: tall);

    expect(find.byType(BlockList), findsNothing);
    expect(find.byType(BlockSection), findsNWidgets(2));
  });

  testWidgets('дело завершено — ни списка, ни перехода', (tester) async {
    whenBlocks(archivedAt: DateTime(2026, 10));

    await harness.pump(tester, surfaceSize: tall);
    await tester.tap(sectionTitle('5.35.1 КоАП'));
    await tester.pumpAndSettle();

    expect(find.byType(BlockList), findsNothing);
    expect(find.text('Можно заявлять по 157 УК'), findsOneWidget);
    expect(find.text('Перейти к блоку «157 УК»'), findsNothing);
  });

  testWidgets('снимок: список и свёрнутые разделы (светлая тема, D48)', (
    tester,
  ) async {
    whenBlocks();

    await harness.pump(tester, surfaceSize: tall);

    await expectLater(
      find.byType(PlanScreen),
      matchesGoldenFile('goldens/plan_blocks.png'),
    );
  });
}
