part of 'case_hub_bloc.dart';

enum CaseHubPhase { loading, ready, error }

/// Какая ошибка: от неё текст и выход.
enum CaseHubError {
  /// Нет сети — «Повторить».
  offline,

  /// Сервер — «Повторить».
  server,

  /// Дела нет — «К списку дел».
  notFound,
}

class CaseHubState extends Equatable {
  const CaseHubState({
    required this.caseId,
    this.phase = CaseHubPhase.loading,
    this.data,
    this.error,
    this.cachedHeader,
    this.expanded = const {},
    this.isRestoring = false,
  });

  final String caseId;
  final CaseHubPhase phase;

  /// Дело с ПДн — только в памяти экрана.
  final CaseHubData? data;

  final CaseHubError? error;

  /// Без сети — сводка дела из кэша списка: шапка «название · должник»
  /// (Д-104). Только пока дело не загружено.
  final CaseSummary? cachedHeader;

  /// Раскрытые секции фактов.
  final Set<FactSectionKind> expanded;

  /// «Вернуть в работу» в загрузке (AG-0031).
  final bool isRestoring;

  /// [error] — обёрткой: успешная загрузка сбрасывает прошлую ошибку
  /// (`ValueWrapper(null)`), а не оставляет её висеть в `ready`.
  CaseHubState copyWith({
    CaseHubPhase? phase,
    CaseHubData? data,
    ValueWrapper<CaseHubError>? error,
    ValueWrapper<CaseSummary>? cachedHeader,
    Set<FactSectionKind>? expanded,
    bool? isRestoring,
  }) => CaseHubState(
    caseId: caseId,
    phase: phase ?? this.phase,
    data: data ?? this.data,
    error: error == null ? this.error : error.value,
    cachedHeader: cachedHeader == null ? this.cachedHeader : cachedHeader.value,
    expanded: expanded ?? this.expanded,
    isRestoring: isRestoring ?? this.isRestoring,
  );

  @override
  List<Object?> get props => [
    caseId,
    phase,
    data,
    error,
    cachedHeader,
    expanded,
    isRestoring,
  ];
}
