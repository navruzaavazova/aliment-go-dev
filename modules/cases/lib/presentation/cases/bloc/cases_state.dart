part of 'cases_bloc.dart';

/// Состояния S2 («02 Дела»).
enum CasesPhase {
  /// Скелеты карточек; без скелета «Сейчас» (Д-83).
  loading,

  /// Дел нет — «Пока нет ни одного дела» и «Что понадобится».
  empty,

  /// «Сейчас» и карточки дел.
  list,

  /// Нет сети и кэша нет — «Нет соединения» и «Повторить» (Д-104).
  offline,

  /// `5xx` и кэша нет — «Не удалось загрузить дела» и «Повторить».
  serverError,
}

class CasesState extends Equatable {
  const CasesState({
    this.phase = CasesPhase.loading,
    this.overview,
    this.isStarting = false,
    this.openingCaseId,
  });

  final CasesPhase phase;
  final CasesOverview? overview;

  /// «Новое дело» досылает законченную анкету — кнопка занята.
  final bool isStarting;

  /// «Открыть жалобу» по делу дотягивает шаг плана — кнопка повода этого
  /// дела в загрузке.
  final String? openingCaseId;

  bool get isGuest => overview?.isGuest ?? false;

  CasesState copyWith({
    CasesPhase? phase,
    CasesOverview? overview,
    bool? isStarting,
    ValueWrapper<String>? openingCaseId,
  }) => CasesState(
    phase: phase ?? this.phase,
    overview: overview ?? this.overview,
    isStarting: isStarting ?? this.isStarting,
    openingCaseId: openingCaseId == null
        ? this.openingCaseId
        : openingCaseId.value,
  );

  @override
  List<Object?> get props => [phase, overview, isStarting, openingCaseId];
}
