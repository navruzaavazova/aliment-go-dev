import 'package:case_data/case_data.dart';
import 'package:cases/domain/entities/case_list_item.dart';
import 'package:cases/domain/entities/now_item.dart';
import 'package:cases/domain/now_picker.dart';
import 'package:equatable/equatable.dart';

/// Почему S2 показывает список с устройства, а не свежий (Д-104).
enum CasesStaleReason {
  /// Нет сети.
  offline,

  /// Сервер ответил `5xx`.
  serverError,
}

/// Всё, что рисует S2: карточки дел, «Сейчас» и гость ли человек.
class CasesOverview extends Equatable {
  const CasesOverview({
    required this.cases,
    required this.now,
    required this.isGuest,
    this.archived = const [],
    this.staleReason,
  });

  /// В порядке S2 (`CaseOrder`, SPEC AG-0030 §3): срочное сверху,
  /// черновики в конце.
  final List<CaseListItem> cases;
  final NowSelection now;
  final bool isGuest;

  /// «Завершённые · N» (AG-0031): по дате завершения, новые сверху. Вне
  /// «Сейчас», «Ещё N дел», «ДЕЛА · N» и выбора полной карточки.
  final List<CaseSummary> archived;

  /// Список — из кэша последнего удачного ответа (D70); `null` — свежий.
  final CasesStaleReason? staleReason;

  /// Дел нет совсем — ни в работе, ни завершённых.
  bool get isEmpty => cases.isEmpty && archived.isEmpty;

  /// Дел в работе нет, завершённые есть (Д-105).
  bool get isOnlyArchived => cases.isEmpty && archived.isNotEmpty;

  bool get isStale => staleReason != null;

  /// Без дел, которые ждут удаления, и без анкеты, если удаляется она
  /// (AG-0031): тост «Отменить» висит, а карточки уже нет. Порядок
  /// списка сохраняется, «Сейчас» пересчитывается.
  CasesOverview without({
    Set<String> caseIds = const {},
    bool localDraft = false,
  }) {
    if (caseIds.isEmpty && !localDraft) return this;

    bool isKept(String? caseId) =>
        caseId == null ? !localDraft : !caseIds.contains(caseId);
    final kept = [
      for (final item in cases)
        if (isKept(item.summary?.id)) item,
    ];

    return CasesOverview(
      cases: kept,
      now: NowPicker.pick(kept),
      isGuest: isGuest,
      archived: [
        for (final item in archived)
          if (isKept(item.id)) item,
      ],
      staleReason: staleReason,
    );
  }

  @override
  List<Object?> get props => [cases, now, isGuest, archived, staleReason];
}
