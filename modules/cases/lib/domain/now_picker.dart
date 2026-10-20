import 'package:case_data/case_data.dart';
import 'package:cases/domain/entities/now_item.dart';
import 'package:cases/domain/entities/now_kind.dart';

/// Выбор карточки «Сейчас» и порядка шита «Ещё N дел» (D68, SPEC §3).
///
/// Выбор клиентский, а не серверный: в нём участвуют локальный черновик
/// анкеты и отметки «открыто» на устройстве. Поэтому логика здесь, а не
/// в `alimony_core`, которое переезжает на бэкенд.
///
/// - Повод дела — серверный `next_action`; `null` и незнакомый `kind` —
///   повода нет. Идёт разбор (`active_turn_id`) — повода нет.
/// - Анкета не закончена — «Закончите анкету», уровень «нужны данные».
///   Её дело — по `case_id` черновика; нет его в списке (не создано, гость) —
///   отдельный повод без дела. В одном деле несколько поводов — старший.
/// - Порядок: уровень; при равном — последнее открытое на устройстве;
///   без отметки — свежее по `updated_at`. Отметки на дела, которых нет
///   в списке, ни на что не влияют.
abstract final class NowPicker {
  static NowSelection pick({
    required List<CaseSummary> cases,
    required LocalIntakeDraft? draft,
    required Map<String, DateTime> lastOpened,
  }) {
    final unfinished = draft != null && !draft.finished ? draft : null;
    final candidates = <_Candidate>[];
    var isDraftPlaced = false;

    for (final summary in cases) {
      final hasDraft = unfinished != null && unfinished.caseId == summary.id;
      if (hasDraft) isDraftPlaced = true;
      if (summary.activeTurnId != null) continue;

      final server = _serverItem(summary);
      final local = hasDraft
          ? NowItem(
              kind: NowKind.intakeUnfinished,
              caseId: summary.id,
              caseTitle: summary.title,
            )
          : null;
      final item = switch ((server, local)) {
        (final a?, final b?) => a.kind.rank <= b.kind.rank ? a : b,
        (final a?, null) => a,
        (null, final b?) => b,
        (null, null) => null,
      };
      if (item == null) continue;

      candidates.add(
        _Candidate(
          item,
          lastOpened: lastOpened[summary.id],
          updatedAt: summary.updatedAt,
        ),
      );
    }

    if (unfinished != null && !isDraftPlaced) {
      candidates.add(const _Candidate(NowItem(kind: NowKind.intakeUnfinished)));
    }

    candidates.sort(_compare);

    return NowSelection([for (final candidate in candidates) candidate.item]);
  }

  static NowItem? _serverItem(CaseSummary summary) {
    final action = summary.nextAction;
    if (action == null) return null;

    final kind = switch (action.kind) {
      NextActionKind.responseOverdue => NowKind.responseOverdue,
      NextActionKind.appealRunning => NowKind.appealRunning,
      NextActionKind.stop => NowKind.stop,
      NextActionKind.missingData => NowKind.missingData,
      NextActionKind.readyToSubmit => NowKind.readyToSubmit,
      NextActionKind.planStale => NowKind.planStale,
      NextActionKind.unknown => null,
    };
    if (kind == null) return null;

    return NowItem(
      kind: kind,
      caseId: summary.id,
      caseTitle: summary.title,
      action: action,
    );
  }

  static int _compare(_Candidate a, _Candidate b) {
    final byRank = a.item.kind.rank.compareTo(b.item.kind.rank);
    if (byRank != 0) return byRank;

    final byOpened = _newerFirst(a.lastOpened, b.lastOpened);
    if (byOpened != 0) return byOpened;

    return _newerFirst(a.updatedAt, b.updatedAt);
  }

  /// Свежее — раньше; без даты — после всех с датой.
  static int _newerFirst(DateTime? a, DateTime? b) => switch ((a, b)) {
    (final x?, final y?) => y.compareTo(x),
    (_?, null) => -1,
    (null, _?) => 1,
    (null, null) => 0,
  };
}

class _Candidate {
  const _Candidate(this.item, {this.lastOpened, this.updatedAt});

  final NowItem item;
  final DateTime? lastOpened;
  final DateTime? updatedAt;
}
