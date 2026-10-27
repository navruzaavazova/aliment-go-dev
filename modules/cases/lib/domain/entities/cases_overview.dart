import 'package:cases/domain/entities/case_list_item.dart';
import 'package:cases/domain/entities/now_item.dart';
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
    this.staleReason,
  });

  /// В порядке S2 (`CaseOrder`, SPEC AG-0030 §3): срочное сверху,
  /// черновики в конце.
  final List<CaseListItem> cases;
  final NowSelection now;
  final bool isGuest;

  /// Список — из кэша последнего удачного ответа (D70); `null` — свежий.
  final CasesStaleReason? staleReason;

  bool get isEmpty => cases.isEmpty;

  bool get isStale => staleReason != null;

  @override
  List<Object?> get props => [cases, now, isGuest, staleReason];
}
