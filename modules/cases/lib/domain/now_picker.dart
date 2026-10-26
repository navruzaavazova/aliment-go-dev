import 'package:cases/domain/entities/case_list_item.dart';
import 'package:cases/domain/entities/now_item.dart';

/// «Сейчас» и шит «Ещё N дел» (SPEC AG-0030 §1, D69): дела уровней 1–6
/// в порядке уже отсортированного списка — «Сейчас» совпадает с первой
/// такой карточкой (П-1). Идёт разбор, ждём ответ и черновик — повода нет.
abstract final class NowPicker {
  static NowSelection pick(List<CaseListItem> sorted) => NowSelection([
    for (final item in sorted)
      if ((item.summary, item.state.kind) case (final summary?, final kind?)
          when kind.needsAction)
        NowItem(summary: summary, kind: kind, state: item.state),
  ]);
}
