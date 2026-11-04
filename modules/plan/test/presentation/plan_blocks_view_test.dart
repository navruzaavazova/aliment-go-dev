import 'package:alimony_core/alimony_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plan/presentation/plan_screen.dart';
import 'package:ui_kit/ui_kit.dart';

import '../support/plan_fixture.dart';
import '../support/plan_harness.dart';

/// Спецблоки на S8 (AG-0037, D74, макет AG-0035 П1, П3, П4).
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

  testWidgets(
    '«Что ещё можно сделать» — после шагов, подписи строк по состоянию',
    (tester) async {
      whenBlocks();

      await harness.pump(tester, surfaceSize: tall);

      expect(find.text('ЧТО ЕЩЁ МОЖНО СДЕЛАТЬ · 4'), findsOneWidget);
      expect(find.text('Шаги 2–3 в плане'), findsOneWidget);
      expect(find.text('Шаг 4 в плане'), findsOneWidget);
      expect(find.text('Взыскать неустойку'), findsOneWidget);
      final steps = tester.getTopLeft(find.text('ШАГИ · 5')).dy;
      final blocks = tester
          .getTopLeft(find.text('ЧТО ЕЩЁ МОЖНО СДЕЛАТЬ · 4'))
          .dy;
      expect(steps, lessThan(blocks));
    },
  );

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

  testWidgets('метка блока у шага и «Перейти к блоку»', (tester) async {
    whenBlocks();

    await harness.pump(tester, surfaceSize: tall);

    expect(find.text('РОЗЫСК'), findsNWidgets(2));
    await tester.tap(find.text('Перейти к блоку «157 УК»'));
    await tester.pumpAndSettle();

    expect(harness.router.blocks, [('uk_157', true)]);
  });

  testWidgets('«Не возбуждено» — списка нет, метки на месте', (tester) async {
    whenBlocks(status: EnforcementStatus.notOpened);

    await harness.pump(tester, surfaceSize: tall);

    expect(find.byType(BlockList), findsNothing);
    expect(find.text('РОЗЫСК'), findsNWidgets(2));
  });

  testWidgets('дело завершено — ни списка, ни перехода', (tester) async {
    whenBlocks(archivedAt: DateTime(2026, 10));

    await harness.pump(tester, surfaceSize: tall);

    expect(find.byType(BlockList), findsNothing);
    expect(find.text('Перейти к блоку «157 УК»'), findsNothing);
  });

  testWidgets('снимок: метки, переход и список (светлая тема, D48)', (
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
