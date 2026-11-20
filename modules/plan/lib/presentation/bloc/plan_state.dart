part of 'plan_bloc.dart';

/// Состояния S8.
enum PlanScreenPhase {
  /// Ход, дело и каталог грузятся — скелет плана.
  loading,

  /// План: S8 или S8-wait — по [PlanScreenData.hasDocuments].
  plan,

  /// «Действий не требуется» — план `no_action` без шагов (D74).
  noAction,

  /// S8-stop «нужен юрист».
  stop,

  /// Не загрузилось: с «Повторить» ([PlanState.canRetry]) или только к делу.
  error,
}

/// Состояние S8.
class PlanState extends Equatable {
  const PlanState({
    required this.target,
    this.phase = PlanScreenPhase.loading,
    this.data,
    this.stop,
    this.canRetry = true,
    this.download,
    this.sectionOverrides = const {},
    this.guides = const {},
  });

  final PlanTarget target;
  final PlanScreenPhase phase;

  /// План — при [PlanScreenPhase.plan] и [PlanScreenPhase.noAction].
  final PlanScreenData? data;

  /// Стоп — при [PlanScreenPhase.stop].
  final PlanStopped? stop;

  /// Ошибку можно повторить: не `404` хода или дела.
  final bool canRetry;

  /// Идёт скачивание: «Скачать все» в loading или спиннер в строке;
  /// остальные кнопки скачивания неактивны. `null` — ничего не качается.
  final PlanDownloadTarget? download;

  /// Выбор пользователя «раскрыт / свёрнут» по `blockId` раздела (AG-0044):
  /// держится, пока открыт S8, в том числе после тихой перезагрузки плана
  /// (D61). Блока, которого больше нет в плане, просто не читается.
  final Map<String, bool> sectionOverrides;

  /// PDF-инструкции шагов по `guideId` (D83): скачивается, скачано, ошибка.
  /// Нет записи — «Скачать».
  final Map<String, PlanGuideStatus> guides;

  /// Состояние PDF [guideId]; нет записи — [PlanGuideStatus.idle].
  PlanGuideStatus guideOf(String guideId) =>
      guides[guideId] ?? PlanGuideStatus.idle;

  /// Раздел раскрыт: выбор пользователя, иначе правило по умолчанию.
  bool isSectionExpanded(PlanBlockSection section) =>
      sectionOverrides[section.blockId] ?? section.expandedByDefault;

  /// Готовые документы комплекта — «Скачать все» показывается, если они есть.
  DownloadBundle? get bundle {
    final plan = data;

    return plan == null ? null : DownloadBundle.fromPlan(plan);
  }

  PlanState copyWith({
    PlanScreenPhase? phase,
    PlanScreenData? data,
    PlanStopped? stop,
    bool? canRetry,
    Map<String, bool>? sectionOverrides,
    Map<String, PlanGuideStatus>? guides,
  }) => PlanState(
    target: target,
    phase: phase ?? this.phase,
    data: data ?? this.data,
    stop: stop ?? this.stop,
    canRetry: canRetry ?? this.canRetry,
    download: download,
    sectionOverrides: sectionOverrides ?? this.sectionOverrides,
    guides: guides ?? this.guides,
  );

  /// То же состояние с PDF [guideId] в [status].
  PlanState withGuide(String guideId, PlanGuideStatus status) =>
      copyWith(guides: {...guides, guideId: status});

  /// То же состояние с другим скачиванием; `null` — скачивание кончилось.
  PlanState withDownload(PlanDownloadTarget? download) => PlanState(
    target: target,
    phase: phase,
    data: data,
    stop: stop,
    canRetry: canRetry,
    download: download,
    sectionOverrides: sectionOverrides,
    guides: guides,
  );

  @override
  List<Object?> get props => [
    target,
    phase,
    data,
    stop,
    canRetry,
    download,
    sectionOverrides,
    guides,
  ];
}
