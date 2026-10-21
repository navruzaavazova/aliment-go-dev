part of 'cases_bloc.dart';

/// Состояния S2 («02 Дела»).
enum CasesPhase {
  /// Скелеты карточек; без скелета «Сейчас» (Д-83).
  loading,

  /// Дел нет — «Пока нет ни одного дела» и «Что понадобится».
  empty,

  /// «Сейчас» и карточки дел.
  list,

  /// Нет сети или `5xx` — «Нет связи» и «Повторить».
  offline,
}

class CasesState extends Equatable {
  const CasesState({
    this.phase = CasesPhase.loading,
    this.overview,
    this.isStarting = false,
  });

  final CasesPhase phase;
  final CasesOverview? overview;

  /// «Новое дело» досылает законченную анкету — кнопка занята.
  final bool isStarting;

  bool get isGuest => overview?.isGuest ?? false;

  CasesState copyWith({
    CasesPhase? phase,
    CasesOverview? overview,
    bool? isStarting,
  }) => CasesState(
    phase: phase ?? this.phase,
    overview: overview ?? this.overview,
    isStarting: isStarting ?? this.isStarting,
  );

  @override
  List<Object?> get props => [phase, overview, isStarting];
}
