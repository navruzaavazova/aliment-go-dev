import 'package:case_data/case_data.dart';
import 'package:cases/domain/case_order.dart';
import 'package:cases/domain/case_state_resolver.dart';
import 'package:cases/domain/entities/case_list_item.dart';
import 'package:cases/domain/entities/cases_overview.dart';
import 'package:cases/domain/now_picker.dart';

/// Список дел, черновик анкеты и гостевые пометки → [CasesOverview]
/// (D68, D69).
///
/// Состояние карточки — [CaseStateResolver], порядок — [CaseOrder],
/// «Сейчас» — [NowPicker] поверх отсортированного списка: одна функция
/// приоритета на всё.
///
/// Анкета без дела в списке — своя карточка «Черновик»: дело ещё не создано
/// (гость, нет сети) или черновик не закончен, а дела на сервере уже нет.
/// Законченная анкета, чьё дело есть, второй карточки не даёт: дубль
/// недопустим.
abstract final class CasesBuilder {
  static CasesOverview build({
    required List<CaseSummary> cases,
    required LocalIntakeDraft? draft,
    required Set<String> transferred,
    required DateTime today,
    required bool isGuest,
    CasesStaleReason? staleReason,
  }) {
    final ids = {for (final summary in cases) summary.id};
    final draftCaseId = draft?.caseId;
    final hasLocalCard =
        draft != null &&
        (draftCaseId == null ||
            (!draft.finished && !ids.contains(draftCaseId)));

    final sorted = CaseOrder.sort([
      if (hasLocalCard) CaseListItem.localDraft(draft),
      for (final summary in cases)
        CaseListItem(
          summary: summary,
          state: CaseStateResolver.resolve(summary, draft: draft, today: today),
          isTransferred: transferred.contains(summary.id),
        ),
    ]);

    return CasesOverview(
      cases: sorted,
      now: NowPicker.pick(sorted),
      isGuest: isGuest,
      staleReason: staleReason,
    );
  }
}
