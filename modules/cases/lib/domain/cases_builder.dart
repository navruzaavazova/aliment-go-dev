import 'package:case_data/case_data.dart';
import 'package:cases/domain/case_pill.dart';
import 'package:cases/domain/entities/case_list_item.dart';
import 'package:cases/domain/entities/cases_overview.dart';
import 'package:cases/domain/now_picker.dart';

/// Список дел и черновик анкеты → [CasesOverview] (D68).
///
/// Анкета без дела в списке — своя карточка «Черновик» первой: дело ещё
/// не создано (гость, нет сети) или черновик не закончен, а дела на
/// сервере уже нет. Законченная анкета, чьё дело есть, — второй карточки
/// не даёт: дубль недопустим.
abstract final class CasesBuilder {
  static CasesOverview build({
    required List<CaseSummary> cases,
    required LocalIntakeDraft? draft,
    required Map<String, DateTime> lastOpened,
    required bool isGuest,
  }) {
    final ids = {for (final summary in cases) summary.id};
    final draftCaseId = draft?.caseId;
    final unfinishedCaseId = draft != null && !draft.finished
        ? draftCaseId
        : null;
    final hasLocalCard =
        draft != null &&
        (draftCaseId == null ||
            (!draft.finished && !ids.contains(draftCaseId)));

    return CasesOverview(
      cases: [
        if (hasLocalCard) const CaseListItem.localDraft(),
        for (final summary in cases)
          CaseListItem(
            summary: summary,
            pill: CasePill.of(
              summary,
              hasUnfinishedDraft: unfinishedCaseId == summary.id,
            ),
          ),
      ],
      now: NowPicker.pick(cases: cases, draft: draft, lastOpened: lastOpened),
      isGuest: isGuest,
    );
  }
}
