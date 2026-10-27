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
///
/// Завершённые дела (AG-0031) — отдельно, по дате завершения: в приоритет,
/// «Сейчас» и счётчик списка они не входят.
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
    final active = [
      for (final summary in cases)
        if (!summary.isArchived) summary,
    ];
    final archived = [
      for (final summary in cases)
        if (summary.isArchived) summary,
    ]..sort(_byArchivedAtDesc);
    final draftCaseId = draft?.caseId;
    final hasLocalCard =
        draft != null &&
        (draftCaseId == null ||
            (!draft.finished && !ids.contains(draftCaseId)));

    final sorted = CaseOrder.sort([
      if (hasLocalCard) CaseListItem.localDraft(draft),
      for (final summary in active)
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
      archived: archived,
      staleReason: staleReason,
    );
  }

  /// Новые сверху; без даты — в конец, при равенстве — по `id`.
  static int _byArchivedAtDesc(CaseSummary a, CaseSummary b) {
    final byDate = switch ((a.archivedAt, b.archivedAt)) {
      (final x?, final y?) => y.compareTo(x),
      (null, null) => 0,
      (null, _) => 1,
      (_, null) => -1,
    };

    return byDate != 0 ? byDate : a.id.compareTo(b.id);
  }
}
