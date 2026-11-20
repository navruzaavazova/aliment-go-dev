part of 'case_history_bloc.dart';

/// Состояния S10. Пустого нет: «Дело создано» есть всегда (SPEC §2).
enum CaseHistoryPhase {
  /// Первая страница грузится.
  loading,

  /// Лента.
  list,

  /// Первая страница не загрузилась — по [CaseHistoryState.error].
  error,
}

enum CaseHistoryError {
  /// Нет сети — «Повторить».
  offline,

  /// Сервер — «Повторить».
  server,

  /// Дела нет — «К списку дел».
  notFound,
}

/// Догрузка следующей страницы.
enum CaseHistoryMore {
  idle,
  loading,

  /// Не догрузилась — в конце ленты «Повторить».
  failed,
}

class CaseHistoryState extends Equatable {
  const CaseHistoryState({
    required this.target,
    this.phase = CaseHistoryPhase.loading,
    this.items = const [],
    this.catalog,
    this.nextCursor,
    this.error,
    this.more = CaseHistoryMore.idle,
  });

  final CaseHistoryTarget target;
  final CaseHistoryPhase phase;

  /// События всех загруженных страниц, с ходами: лента их не показывает
  /// ([days]), а черновик ([isDraft]) по ним решается.
  final List<CaseHistoryItem> items;

  final Catalog? catalog;
  final String? nextCursor;

  final CaseHistoryError? error;
  final CaseHistoryMore more;

  bool get hasMore => nextCursor != null;

  List<HistoryDay> get days => HistoryTimeline.days(items);

  HistoryPlanVersion? get currentPlan => HistoryTimeline.currentPlan(items);

  bool get isDraft => HistoryTimeline.isDraft(items, hasMore: hasMore);

  CaseHistoryState copyWith({
    CaseHistoryPhase? phase,
    List<CaseHistoryItem>? items,
    Catalog? catalog,
    String? Function()? nextCursor,
    CaseHistoryError? error,
    CaseHistoryMore? more,
  }) => CaseHistoryState(
    target: target,
    phase: phase ?? this.phase,
    items: items ?? this.items,
    catalog: catalog ?? this.catalog,
    nextCursor: nextCursor == null ? this.nextCursor : nextCursor(),
    error: error ?? this.error,
    more: more ?? this.more,
  );

  @override
  List<Object?> get props => [
    target,
    phase,
    items,
    catalog,
    nextCursor,
    error,
    more,
  ];
}
