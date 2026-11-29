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
    this.factsExpanded,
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

  /// «Факты дела» целиком (AG-0051, D85): выбор пользователя; `null` — не
  /// выбирал, раскрытие следует за делом ([isFactsExpanded]). Живёт, пока
  /// S3 в стеке: тихое перечитывание его не сбрасывает.
  final bool? factsExpanded;

  /// Раскрыты ли «Факты дела»: выбор пользователя, иначе по делу — есть
  /// карточка плана (в том числе устаревшего) — свёрнуты, плана нет
  /// (черновик, идёт разбор, stop) — раскрыты (SPEC AG-0051 §6).
  bool isFactsExpanded(CaseHubData data) => factsExpanded ?? data.plan == null;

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
    bool? factsExpanded,
    bool? isRestoring,
  }) => CaseHubState(
    caseId: caseId,
    phase: phase ?? this.phase,
    data: data ?? this.data,
    error: error == null ? this.error : error.value,
    cachedHeader: cachedHeader == null ? this.cachedHeader : cachedHeader.value,
    expanded: expanded ?? this.expanded,
    factsExpanded: factsExpanded ?? this.factsExpanded,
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
    factsExpanded,
    isRestoring,
  ];
}
