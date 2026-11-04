import 'package:alimony_core/alimony_core.dart';
import 'package:plan/domain/entities/plan_block_item.dart';
import 'package:reference/reference.dart';

/// Спецблоки плана для S8 (AG-0037, D74) — чистые функции.
///
/// - Список «Что ещё можно сделать» — блоки банка: «в плане», если у плана
///   есть шаги блока (`in_plan` ⇔ шаги, architecture §7.6), иначе
///   «закрыт» по `Plan.blocks`, иначе «не начат». Порядок — «в плане» →
///   «не начат» → «закрыт», внутри — по `order` банка.
/// - Блока плана нет в банке (кэш старше плана) — блок не показывается,
///   у шага нет метки и перехода.
/// - Список только при «Возбуждено» (Э1: при «Не возбуждено» и
///   «Окончено» его нет) и не в режиме только чтения — это решает
///   вызывающий через `showList`.
abstract final class PlanBlocks {
  static List<PlanBlockItem> list(
    Plan plan,
    QuestionBank bank, {
    required bool showList,
  }) {
    if (!showList) return const [];

    final closed = {
      for (final block in plan.blocks)
        if (block.state == BlockState.closed) block.blockId: block.reasonCode,
    };
    // Пара «состояние, порядок банка»: на стабильность `sort` не опираемся —
    // у списков длиннее 32 она в Dart не гарантирована (ревью AG-0037).
    final order = {
      for (final (index, block) in bank.blocks.indexed) block.id: index,
    };
    final items = [for (final block in bank.blocks) _item(block, plan, closed)]
      ..sort((a, b) {
        final byState = a.state.index.compareTo(b.state.index);

        return byState != 0
            ? byState
            : (order[a.blockId] ?? 0).compareTo(order[b.blockId] ?? 0);
      });

    return List.unmodifiable(items);
  }

  /// Название блока шага — метка над заголовком; `null` — базовый шаг
  /// или блока нет в банке.
  static String? labelOf(PlanStep step, QuestionBank? bank) =>
      bank?.block(step.blockId)?.title;

  /// Переход «Перейти к блоку» шага; `null` — перехода нет или блока
  /// нет в банке. Блок уже в плане — с его первым шагом: переход ведёт
  /// к шагам, как строка списка.
  static PlanBlockLink? linkOf(PlanStep step, Plan plan, QuestionBank? bank) {
    final block = bank?.block(step.goToBlock);
    if (block == null) return null;

    final numbers = _stepsOf(plan, block.id);

    return PlanBlockLink(
      blockId: block.id,
      title: block.title,
      firstStep: numbers.firstOrNull,
      isClosed:
          numbers.isEmpty &&
          plan.blocks.any(
            (entry) =>
                entry.blockId == block.id && entry.state == BlockState.closed,
          ),
    );
  }

  /// Пункты чек-листа шага по `checklist_id` — сначала в блоке шага, затем
  /// во всём банке; id нет в банке или банка нет — пусто, шаг без чек-листа.
  static List<String> checklistOf(PlanStep step, QuestionBank? bank) {
    final id = step.checklistId;
    if (id == null || bank == null) return const [];

    final own = bank.block(step.blockId);
    for (final block in [?own, ...bank.blocks]) {
      for (final checklist in block.checklists) {
        if (checklist.id == id) return checklist.items;
      }
    }

    return const [];
  }

  static PlanBlockItem _item(
    QuestionBlock block,
    Plan plan,
    Map<String, String?> closed,
  ) {
    final numbers = _stepsOf(plan, block.id);

    if (numbers.isNotEmpty) {
      return PlanBlockItem(
        blockId: block.id,
        title: block.title,
        state: PlanBlockState.inPlan,
        hint: block.hint,
        firstStep: numbers.first,
        lastStep: numbers.last,
      );
    }

    if (closed.containsKey(block.id)) {
      return PlanBlockItem(
        blockId: block.id,
        title: block.title,
        state: PlanBlockState.closed,
        closedReason: block.closedReasonText(closed[block.id]),
      );
    }

    return PlanBlockItem(
      blockId: block.id,
      title: block.title,
      state: PlanBlockState.notStarted,
      hint: block.hint,
    );
  }

  /// Номера шагов блока по возрастанию.
  static List<int> _stepsOf(Plan plan, String blockId) => [
    for (final step in plan.steps)
      if (step.blockId == blockId) step.n,
  ]..sort();
}
