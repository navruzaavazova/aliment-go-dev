import 'package:alimony_core/alimony_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plan/domain/entities/plan_block_item.dart';
import 'package:plan/domain/entities/plan_screen_data.dart';
import 'package:plan/domain/plan_blocks.dart';
import 'package:plan/domain/plan_grouping.dart';
import 'package:reference/reference.dart';

import '../support/plan_fixture.dart';

void main() {
  final plan = PlanFixture.withBlocks();
  final bank = PlanFixture.blockBank;

  group('PlanBlocks.list — строки шита (D74, D85)', () {
    final items = PlanBlocks.list(plan, bank, showList: true);

    test('без блоков в плане: не начат → закрыт', () {
      expect(items.map((item) => (item.blockId, item.state)), [
        ('penalty', PlanBlockState.notStarted),
        ('uk_157', PlanBlockState.closed),
      ]);
    });

    test('в плане — по шагам с block_id, даже если Plan.blocks «закрыт»', () {
      // «5.35.1» закрыт в `Plan.blocks`, но его шаг в плане — раздел, не шит.
      expect(
        items.map((item) => item.blockId),
        isNot(anyOf(contains('search'), contains('koap_5_35_1'))),
      );
    });

    test('все блоки банка в плане — пусто', () {
      final all = Plan(
        id: 'p',
        caseId: 'c',
        turnId: 't',
        version: 1,
        createdAt: PlanFixture.createdAt,
        algorithm: PlanAlgorithm.base,
        summary: '',
        steps: [
          for (final (index, block) in bank.blocks.indexed)
            PlanFixture.step(n: index + 1, blockId: block.id),
        ],
      );

      expect(PlanBlocks.list(all, bank, showList: true), isEmpty);
    });

    test('закрыт — причина клиента по коду; кода нет — без причины', () {
      final closed = PlanBlocks.list(
        Plan(
          id: 'p',
          caseId: 'c',
          turnId: 't',
          version: 1,
          createdAt: PlanFixture.createdAt,
          algorithm: PlanAlgorithm.base,
          summary: '',
          blocks: const [
            PlanBlock(
              blockId: 'koap_5_35_1',
              state: BlockState.closed,
              reasonCode: 'no_grounds',
            ),
            PlanBlock(
              blockId: 'search',
              state: BlockState.closed,
              reasonCode: 'unknown_code',
            ),
          ],
        ),
        bank,
        showList: true,
      );

      expect(
        closed.firstWhere((item) => item.blockId == 'koap_5_35_1').closedReason,
        'Нет оснований — нужно 3 месяца неуплаты',
      );
      expect(
        closed.firstWhere((item) => item.blockId == 'search').closedReason,
        isNull,
      );
    });

    test('блока плана нет в банке — не показывается', () {
      expect(items.map((item) => item.blockId), isNot(contains('ghost')));
    });

    test('не начат — пояснение из банка', () {
      expect(items.first.hint, 'Взыскать неустойку');
    });

    test(
      '40 блоков — не начат → закрыт, внутри по order (без опоры на sort)',
      () {
        final many = QuestionBank(
          version: 'v9',
          questions: const [],
          blocks: [
            for (var order = 1; order <= 40; order++)
              QuestionBlock(
                id: 'b$order',
                title: 'Блок $order',
                hint: '',
                order: order,
              ),
          ],
        );
        // Каждый третий — в плане, каждый пятый — закрыт: состояния вперемешку.
        final mixed = Plan(
          id: 'p',
          caseId: 'c',
          turnId: 't',
          version: 1,
          createdAt: PlanFixture.createdAt,
          algorithm: PlanAlgorithm.base,
          summary: '',
          steps: [
            for (var order = 3; order <= 40; order += 3)
              PlanFixture.step(n: order, blockId: 'b$order'),
          ],
          blocks: [
            for (var order = 5; order <= 40; order += 5)
              if (order % 3 != 0)
                PlanBlock(blockId: 'b$order', state: BlockState.closed),
          ],
        );

        final items = PlanBlocks.list(mixed, many, showList: true);
        final orders = [
          for (final item in items) int.parse(item.blockId.substring(1)),
        ];

        // Блоки с шагами (каждый третий) — разделами, не в шите.
        expect(orders.where((order) => order % 3 == 0), isEmpty);
        expect(items, hasLength(40 - 13));

        for (final state in PlanBlockState.values) {
          final inState = [
            for (final (index, item) in items.indexed)
              if (item.state == state) orders[index],
          ];
          expect(inState, [...inState]..sort(), reason: '$state');
        }
        expect(
          items.map((item) => item.state.index).toList(),
          [...items.map((item) => item.state.index)]..sort(),
        );
      },
    );

    test('showList: false — пусто', () {
      expect(PlanBlocks.list(plan, bank, showList: false), isEmpty);
    });
  });

  group('переход шага', () {
    test('go_to_block в блок «в плане» — к разделу (ревью, AG-0044)', () {
      final step = PlanFixture.step(n: 9, goToBlock: 'search');

      expect(
        PlanBlocks.linkOf(step, plan, bank),
        const PlanBlockLink(blockId: 'search', title: 'Розыск', inPlan: true),
      );
    });

    test('go_to_block — название и «закрыт», если шагов блока нет', () {
      final step = plan.steps.firstWhere((step) => step.n == 4);

      expect(
        PlanBlocks.linkOf(step, plan, bank),
        const PlanBlockLink(blockId: 'uk_157', title: '157 УК', isClosed: true),
      );
    });
  });

  group('PlanGrouping: где шит есть', () {
    PlanScreenData build({
      EnforcementStatus? status = EnforcementStatus.active,
      DateTime? archivedAt,
      PlanVersionArchive? archive,
      bool withBank = true,
    }) => PlanGrouping.build(
      plan: plan,
      caseTitle: PlanFixture.caseTitle,
      facts: PlanFixture.factsWith(status),
      catalog: PlanFixture.catalog,
      resolver: DeadlineResolver(WorkingDayCalendar.ru()),
      today: PlanFixture.today,
      archivedAt: archivedAt,
      archive: archive,
      bank: withBank ? bank : null,
    );

    PlanStepItem byN(PlanScreenData data, int n) =>
        data.allSteps.firstWhere((step) => step.planNumber == n);

    test('«Возбуждено» — шит без блоков в плане и разделы', () {
      final data = build();

      expect(data.blocks.map((item) => item.blockId), ['penalty', 'uk_157']);
      expect(data.sections.first.title, 'Розыск');
      expect(byN(data, 4).goToBlock?.blockId, 'uk_157');
    });

    test('«Не возбуждено», «Окончено», статуса нет — без шита', () {
      for (final status in [
        EnforcementStatus.notOpened,
        EnforcementStatus.closed,
        null,
      ]) {
        expect(build(status: status).blocks, isEmpty, reason: '$status');
      }
    });

    test('завершённое дело и прежняя версия — без шита, разделы на месте', () {
      final archived = build(archivedAt: DateTime(2026, 10));
      final version = build(archive: const PlanVersionArchive(version: 1));

      expect(archived.blocks, isEmpty);
      expect(version.blocks, isEmpty);
      expect(version.sections.first.title, 'Розыск');
      expect(byN(version, 4).goToBlock, isNull);
    });

    test('банка нет — без разделов и шита, план целый', () {
      final data = build(withBank: false);

      expect(data.blocks, isEmpty);
      expect(data.sections, isEmpty);
      expect(data.mainSteps, hasLength(5));
    });

    test('старый план без block_id и blocks — не начаты все блоки банка', () {
      final data = PlanGrouping.build(
        plan: PlanFixture.withDocuments(),
        caseTitle: PlanFixture.caseTitle,
        facts: PlanFixture.factsWith(EnforcementStatus.active),
        catalog: PlanFixture.catalog,
        resolver: DeadlineResolver(WorkingDayCalendar.ru()),
        today: PlanFixture.today,
        bank: bank,
      );

      expect(
        data.blocks.map((item) => item.state),
        everyElement(PlanBlockState.notStarted),
      );
      expect(data.sections, isEmpty);
    });
  });
}
