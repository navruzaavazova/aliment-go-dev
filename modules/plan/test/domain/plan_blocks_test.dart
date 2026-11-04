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

  group('PlanBlocks.list (D74)', () {
    final items = PlanBlocks.list(plan, bank, showList: true);

    test('порядок — в плане → не начат → закрыт, внутри по order', () {
      expect(items.map((item) => (item.blockId, item.state)), [
        ('search', PlanBlockState.inPlan),
        ('koap_5_35_1', PlanBlockState.inPlan),
        ('penalty', PlanBlockState.notStarted),
        ('uk_157', PlanBlockState.closed),
      ]);
    });

    test('в плане — по шагам с block_id: номера первого и последнего', () {
      expect(items.first.firstStep, 2);
      expect(items.first.lastStep, 3);
      // Шаги есть — «в плане», даже если Plan.blocks говорит «закрыт».
      expect(items[1].firstStep, 4);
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
      expect(items[2].hint, 'Взыскать неустойку');
    });

    test('40 блоков — внутри состояния по order банка (без опоры на sort)', () {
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
    });

    test('showList: false — пусто', () {
      expect(PlanBlocks.list(plan, bank, showList: false), isEmpty);
    });
  });

  group('метка и переход шага', () {
    test('метка — название блока; базовый шаг и блок вне банка — без неё', () {
      final steps = {for (final step in plan.steps) step.n: step};

      expect(PlanBlocks.labelOf(steps[2]!, bank), 'Розыск');
      expect(PlanBlocks.labelOf(steps[1]!, bank), isNull);
      expect(PlanBlocks.labelOf(steps[5]!, bank), isNull);
      expect(PlanBlocks.labelOf(steps[2]!, null), isNull);
    });

    test('go_to_block в блок «в плане» — первый шаг блока (ревью)', () {
      final step = PlanFixture.step(n: 9, goToBlock: 'search');

      expect(
        PlanBlocks.linkOf(step, plan, bank),
        const PlanBlockLink(blockId: 'search', title: 'Розыск', firstStep: 2),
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

  group('PlanGrouping: где список есть', () {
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

    test('«Возбуждено» — список и метки', () {
      final data = build();

      expect(data.blocks, hasLength(4));
      expect(data.steps[1].blockTitle, 'Розыск');
      expect(data.steps[3].goToBlock?.blockId, 'uk_157');
    });

    test('«Не возбуждено», «Окончено», статуса нет — без списка', () {
      for (final status in [
        EnforcementStatus.notOpened,
        EnforcementStatus.closed,
        null,
      ]) {
        expect(build(status: status).blocks, isEmpty, reason: '$status');
      }
    });

    test('завершённое дело и прежняя версия — без списка, метки на месте', () {
      final archived = build(archivedAt: DateTime(2026, 10));
      final version = build(archive: const PlanVersionArchive(version: 1));

      expect(archived.blocks, isEmpty);
      expect(version.blocks, isEmpty);
      expect(version.steps[1].blockTitle, 'Розыск');
      expect(version.steps[3].goToBlock, isNull);
    });

    test('банка нет — без меток и списка, план целый', () {
      final data = build(withBank: false);

      expect(data.blocks, isEmpty);
      expect(data.steps.map((step) => step.blockTitle), everyElement(isNull));
      expect(data.steps, hasLength(5));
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
      expect(data.steps.map((step) => step.blockTitle), everyElement(isNull));
    });
  });
}
