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
  }) => PlanState(
    target: target,
    phase: phase ?? this.phase,
    data: data ?? this.data,
    stop: stop ?? this.stop,
    canRetry: canRetry ?? this.canRetry,
    download: download,
  );

  /// То же состояние с другим скачиванием; `null` — скачивание кончилось.
  PlanState withDownload(PlanDownloadTarget? download) => PlanState(
    target: target,
    phase: phase,
    data: data,
    stop: stop,
    canRetry: canRetry,
    download: download,
  );

  @override
  List<Object?> get props => [target, phase, data, stop, canRetry, download];
}
