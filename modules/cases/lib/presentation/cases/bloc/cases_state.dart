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
    this.hiddenCaseIds = const {},
    this.isDraftHidden = false,
    this.isArchivedExpanded = false,
  });

  final CasesPhase phase;
  final CasesOverview? overview;

  /// «Новое дело» досылает законченную анкету — кнопка занята.
  final bool isStarting;

  /// «Открыть жалобу» по делу дотягивает шаг плана — кнопка повода этого
  /// дела в загрузке.
  final String? openingCaseId;

  /// Ждут удаления — тост «Отменить» висит, а карточек уже нет (AG-0031).
  final Set<String> hiddenCaseIds;
  final bool isDraftHidden;

  /// «Завершённые» раскрыты; при одних завершённых — всегда (Д-105).
  final bool isArchivedExpanded;

  bool get isGuest => overview?.isGuest ?? false;

  /// То, что видно: без ожидающих удаления.
  CasesOverview? get visible =>
      overview?.without(caseIds: hiddenCaseIds, localDraft: isDraftHidden);

  /// Удалили последнее — пусто, пока висит тост (SPEC §3).
  CasesPhase get shownPhase => switch (phase) {
    CasesPhase.list || CasesPhase.empty =>
      (visible?.isEmpty ?? true) ? CasesPhase.empty : CasesPhase.list,
    _ => phase,
  };

  CasesState copyWith({
    CasesPhase? phase,
    CasesOverview? overview,
    bool? isStarting,
    ValueWrapper<String>? openingCaseId,
    Set<String>? hiddenCaseIds,
    bool? isDraftHidden,
    bool? isArchivedExpanded,
  }) => CasesState(
    phase: phase ?? this.phase,
    overview: overview ?? this.overview,
    isStarting: isStarting ?? this.isStarting,
    openingCaseId: openingCaseId == null
        ? this.openingCaseId
        : openingCaseId.value,
    hiddenCaseIds: hiddenCaseIds ?? this.hiddenCaseIds,
    isDraftHidden: isDraftHidden ?? this.isDraftHidden,
    isArchivedExpanded: isArchivedExpanded ?? this.isArchivedExpanded,
  );

  @override
  List<Object?> get props => [
    phase,
    overview,
    isStarting,
    openingCaseId,
    hiddenCaseIds,
    isDraftHidden,
    isArchivedExpanded,
  ];
}
