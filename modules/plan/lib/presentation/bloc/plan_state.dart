part of 'plan_bloc.dart';

/// Состояния S8.
enum PlanScreenPhase {
  /// Ход, дело и каталог грузятся — скелет плана.
  loading,

  /// План: S8 или S8-wait — по [PlanScreenData.hasDocuments].
  plan,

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
  });

  final PlanTarget target;
  final PlanScreenPhase phase;

  /// План — при [PlanScreenPhase.plan].
  final PlanScreenData? data;

  /// Стоп — при [PlanScreenPhase.stop].
  final PlanStopped? stop;

  /// Ошибку можно повторить: не `404` хода или дела.
  final bool canRetry;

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
  );

  @override
  List<Object?> get props => [target, phase, data, stop, canRetry];
}
