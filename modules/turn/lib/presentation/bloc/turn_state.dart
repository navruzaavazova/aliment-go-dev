part of 'turn_bloc.dart';

/// Три состояния S6 (SPEC модуля 04 §5).
enum TurnPhase {
  /// Скелет плана и подпись «Обычно до 20 секунд…».
  waiting,

  /// «Дольше обычного»: порог 45 с пройден.
  slow,

  /// Ошибка хода — `EmptyState offline`.
  error,
}

/// Почему экран показывает ошибку. Текст пока один на все причины (⏳ Q34),
/// но от причины зависит, что делает «Повторить» и есть ли она вообще.
enum TurnErrorKind {
  /// Ход упал на сервере (`failed`) — повтор создаёт новый ход.
  failed,

  /// Связи нет — повтор возобновляет поллинг того же хода.
  connection,

  /// Хода или дела нет (`404`) или повторять нечем — только «Вернуться
  /// к делу».
  missing,

  /// Ход отменён, а новый не создался — повтор пробует создать его снова.
  restartFailed,
}

/// Состояние S6.
class TurnState extends Equatable {
  const TurnState({
    required this.target,
    this.phase = TurnPhase.waiting,
    this.errorKind,
    this.input,
    this.isBusy = false,
    this.isPaused = false,
  });

  /// Дело и ход, за которым следим: после «Повторить сейчас» ход другой.
  final TurnTarget target;

  final TurnPhase phase;

  /// Заполнено только при [TurnPhase.error].
  final TurnErrorKind? errorKind;

  /// Ввод хода с сервера — им запускается повтор. `null`, пока первый
  /// ответ не пришёл.
  final TurnInput? input;

  /// Запрос отмены или запуска хода в полёте: кнопки не нажимаются.
  final bool isBusy;

  /// Приложение в фоне — поллинга нет.
  final bool isPaused;

  bool get isWaiting => phase == TurnPhase.waiting;

  bool get isSlow => phase == TurnPhase.slow;

  bool get hasError => phase == TurnPhase.error;

  /// «Повторить» на ошибке: есть, когда есть что повторять.
  bool get canRetry => hasError && errorKind != TurnErrorKind.missing;

  /// Экран ошибки по [kind]; занятость снимается — запрос кончился.
  TurnState toError(TurnErrorKind kind) => TurnState(
    target: target,
    phase: TurnPhase.error,
    errorKind: kind,
    input: input,
    isPaused: isPaused,
  );

  TurnState copyWith({
    TurnTarget? target,
    TurnPhase? phase,
    TurnInput? input,
    bool? isBusy,
    bool? isPaused,
    bool clearError = false,
  }) => TurnState(
    target: target ?? this.target,
    phase: phase ?? this.phase,
    errorKind: clearError ? null : errorKind,
    input: input ?? this.input,
    isBusy: isBusy ?? this.isBusy,
    isPaused: isPaused ?? this.isPaused,
  );

  @override
  List<Object?> get props => <Object?>[
    target,
    phase,
    errorKind,
    input,
    isBusy,
    isPaused,
  ];
}
