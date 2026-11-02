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
    this.bank,
    this.catalog,
    this.nextCursor,
    this.expanded = const {},
    this.error,
    this.more = CaseHistoryMore.idle,
  });

  final CaseHistoryTarget target;
  final CaseHistoryPhase phase;

  /// События всех загруженных страниц.
  final List<CaseHistoryItem> items;

  final QuestionBank? bank;
  final Catalog? catalog;
  final String? nextCursor;

  /// Раскрытые ходы — `id` событий.
  final Set<String> expanded;

  final CaseHistoryError? error;
  final CaseHistoryMore more;

  bool get hasMore => nextCursor != null;

  List<HistoryDay> get days => HistoryTimeline.days(items);

  HistoryPlanVersion? get currentPlan => HistoryTimeline.currentPlan(items);

  bool get isDraft => HistoryTimeline.isDraft(items, hasMore: hasMore);

  CaseHistoryState copyWith({
    CaseHistoryPhase? phase,
    List<CaseHistoryItem>? items,
    QuestionBank? bank,
    Catalog? catalog,
    String? Function()? nextCursor,
    Set<String>? expanded,
    CaseHistoryError? error,
    CaseHistoryMore? more,
  }) => CaseHistoryState(
    target: target,
    phase: phase ?? this.phase,
    items: items ?? this.items,
    bank: bank ?? this.bank,
    catalog: catalog ?? this.catalog,
    nextCursor: nextCursor == null ? this.nextCursor : nextCursor(),
    expanded: expanded ?? this.expanded,
    error: error ?? this.error,
    more: more ?? this.more,
  );

  @override
  List<Object?> get props => [
    target,
    phase,
    items,
    bank,
    catalog,
    nextCursor,
    expanded,
    error,
    more,
  ];
}
