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
    this.expanded = const {},
  });

  final String caseId;
  final CaseHubPhase phase;

  /// Дело с ПДн — только в памяти экрана.
  final CaseHubData? data;

  final CaseHubError? error;

  /// Раскрытые секции фактов.
  final Set<FactSectionKind> expanded;

  /// [error] — обёрткой: успешная загрузка сбрасывает прошлую ошибку
  /// (`ValueWrapper(null)`), а не оставляет её висеть в `ready`.
  CaseHubState copyWith({
    CaseHubPhase? phase,
    CaseHubData? data,
    ValueWrapper<CaseHubError>? error,
    Set<FactSectionKind>? expanded,
  }) => CaseHubState(
    caseId: caseId,
    phase: phase ?? this.phase,
    data: data ?? this.data,
    error: error == null ? this.error : error.value,
    expanded: expanded ?? this.expanded,
  );

  @override
  List<Object?> get props => [caseId, phase, data, error, expanded];
}
