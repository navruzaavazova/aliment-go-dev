import 'package:cases/domain/entities/case_list_item.dart';
import 'package:cases/domain/entities/case_state.dart';

/// Порядок карточек S2 (AG-0030 SPEC §3, D69), на клиенте:
/// 1. Уровень [CaseStateKind]; дело без состояния — между ожиданием
///    и черновиками.
/// 2. Срок вышел и ждём ответ — ближайший срок раньше; ждём ответ без
///    срока (все письма в пути) — после.
/// 3. Выход: сначала с идущим сроком жалобы по сроку, затем без срока
///    и с истёкшим — по дате ответа, свежие раньше (Д-97).
/// 4. Остальные — по `updated_at`, свежие раньше; анкета без дела —
///    первой среди черновиков.
/// 5. При равенстве — `id`: порядок не прыгает.
abstract final class CaseOrder {
  static List<CaseListItem> sort(Iterable<CaseListItem> items) =>
      [...items]..sort(compare);

  static int compare(CaseListItem a, CaseListItem b) {
    final byRank = _rank(a).compareTo(_rank(b));
    if (byRank != 0) return byRank;

    final within = switch (a.state.kind) {
      CaseStateKind.overdue => _earlierFirst(_dueOf(a), _dueOf(b)),
      CaseStateKind.awaitingReply => _earlierFirst(_replyOf(a), _replyOf(b)),
      CaseStateKind.appeal => _compareAppeals(a, b),
      _ => _newerFirst(a.summary?.updatedAt, b.summary?.updatedAt),
    };
    if (within != 0) return within;

    return (a.summary?.id ?? '').compareTo(b.summary?.id ?? '');
  }

  /// Удвоенный индекс: дело без состояния встаёт между 7 и 8.
  static int _rank(CaseListItem item) => switch (item.state.kind) {
    final kind? => kind.index * 2,
    null => CaseStateKind.awaitingReply.index * 2 + 1,
  };

  static int _compareAppeals(CaseListItem a, CaseListItem b) {
    final aRunning = a.state.appealDeadline == AppealDeadline.running;
    final bRunning = b.state.appealDeadline == AppealDeadline.running;
    if (aRunning != bRunning) return aRunning ? -1 : 1;

    return aRunning
        ? _earlierFirst(_dueOf(a), _dueOf(b))
        : _newerFirst(
            a.summary?.nextAction?.responseAt,
            b.summary?.nextAction?.responseAt,
            undatedFirst: false,
          );
  }

  static DateTime? _dueOf(CaseListItem item) => item.summary?.nextAction?.dueAt;

  static DateTime? _replyOf(CaseListItem item) =>
      item.summary?.digest.nearestReply?.dueAt;

  /// Раньше — раньше; без даты — после всех с датой.
  static int _earlierFirst(DateTime? a, DateTime? b) => switch ((a, b)) {
    (final x?, final y?) => x.compareTo(y),
    (_?, null) => -1,
    (null, _?) => 1,
    (null, null) => 0,
  };

  /// Свежее — раньше. Без даты — перед всеми с датой ([undatedFirst]:
  /// анкета без дела среди черновиков) или после них.
  static int _newerFirst(
    DateTime? a,
    DateTime? b, {
    bool undatedFirst = true,
  }) => switch ((a, b)) {
    (final x?, final y?) => y.compareTo(x),
    (_?, null) => undatedFirst ? 1 : -1,
    (null, _?) => undatedFirst ? -1 : 1,
    (null, null) => 0,
  };
}
