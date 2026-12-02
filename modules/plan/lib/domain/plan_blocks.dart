import 'package:alimony_core/alimony_core.dart';
import 'package:plan/domain/entities/plan_block_item.dart';
import 'package:reference/reference.dart';

/// Спецблоки плана для S8 (AG-0037, D74) — чистые функции.
///
/// - Шит «Что ещё можно сделать» (AG-0051, D85) — блоки банка, которых
///   нет в плане разделом: «закрыт» по `Plan.blocks`, иначе «не начат».
///   Блоки с шагами в плане (`in_plan` ⇔ шаги, architecture §7.6) в шит
///   не идут — они разделами на S8. Порядок — «не начат» → «закрыт»,
///   внутри — по `order` банка. Пусто — кнопки шита нет.
/// - Блока плана нет в банке (кэш старше плана) — блок не показывается,
///   его шаги — среди основных, перехода нет.
/// - Шит только при «Возбуждено» (Э1: при «Не возбуждено» и
///   «Окончено» блоков нет) и не в режиме только чтения — это решает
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
    final items =
        [
          for (final block in bank.blocks)
            if (!_hasSteps(plan, block.id)) _item(block, closed),
        ]..sort((a, b) {
          final byState = a.state.index.compareTo(b.state.index);

          return byState != 0
              ? byState
              : (order[a.blockId] ?? 0).compareTo(order[b.blockId] ?? 0);
        });

    return List.unmodifiable(items);
  }

  /// Переход «Перейти к блоку» шага; `null` — перехода нет или блока
  /// нет в банке. Блок уже в плане — переход ведёт к его разделу
  /// (AG-0044), мимо шита блоков.
  static PlanBlockLink? linkOf(PlanStep step, Plan plan, QuestionBank? bank) {
    final block = bank?.block(step.goToBlock);
    if (block == null) return null;

    final inPlan = _hasSteps(plan, block.id);

    return PlanBlockLink(
      blockId: block.id,
      title: block.title,
      inPlan: inPlan,
      isClosed:
          !inPlan &&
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

  /// Инструкция клиента шага по `howto_id` (D82) — сначала в блоке шага,
  /// затем во всём банке; id нет в банке или банка нет — `null`, шаг без
  /// инструкции.
  static BlockInstruction? instructionOf(PlanStep step, QuestionBank? bank) {
    final id = step.howtoId;
    if (id == null || bank == null) return null;

    for (final block in _ownFirst(step, bank)) {
      for (final instruction in block.instructions) {
        if (instruction.id == id) return instruction;
      }
    }

    return null;
  }

  /// Фиксированная плашка по коду `warnings[].code` (D82) — сначала в блоке
  /// шага, затем во всём банке; кода в банке нет — `null`: плашка по тексту
  /// модели, как раньше.
  static BlockNote? noteOf(String code, PlanStep step, QuestionBank? bank) =>
      _noteIn(code, step.blockId, bank);

  /// Плашка блока по коду предупреждения блока (D83) — сначала в самом
  /// блоке, затем во всём банке; нет — `null`.
  static BlockNote? blockNoteOf(
    String code,
    String blockId,
    QuestionBank? bank,
  ) => _noteIn(code, blockId, bank);

  /// Плашка с кодом, который читает только приложение (`submit_hint`,
  /// `not_expired_yet`, `overdue_motion`, D89), — только в блоке [blockId]:
  /// у другого блока свой текст, чужой не подставляется. Нет — `null`.
  static BlockNote? ownNoteOf(
    String code,
    String? blockId,
    QuestionBank? bank,
  ) => bank
      ?.block(blockId)
      ?.notes
      .where((note) => note.code == code)
      .firstOrNull;

  static BlockNote? _noteIn(String code, String? blockId, QuestionBank? bank) {
    if (bank == null) return null;

    for (final block in [?bank.block(blockId), ...bank.blocks]) {
      for (final note in block.notes) {
        if (note.code == code) return note;
      }
    }

    return null;
  }

  static List<QuestionBlock> _ownFirst(PlanStep step, QuestionBank bank) {
    final own = bank.block(step.blockId);

    return [?own, ...bank.blocks];
  }

  /// Строка шита — блок без шагов в плане.
  static PlanBlockItem _item(QuestionBlock block, Map<String, String?> closed) {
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

  /// У плана есть шаги блока — раздел на S8 (`in_plan`, D74).
  static bool _hasSteps(Plan plan, String blockId) =>
      plan.steps.any((step) => step.blockId == blockId);
}
