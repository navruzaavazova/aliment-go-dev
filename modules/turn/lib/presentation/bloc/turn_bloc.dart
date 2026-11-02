import 'dart:async';

import 'package:case_data/case_data.dart';
import 'package:common_base/bloc.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:equatable/equatable.dart';
import 'package:turn/domain/entities/cancel_outcome.dart';
import 'package:turn/domain/entities/turn_poll_event.dart';
import 'package:turn/domain/entities/turn_target.dart';
import 'package:turn/domain/usecases/cancel_turn_use_case.dart';
import 'package:turn/domain/usecases/restart_turn_use_case.dart';
import 'package:turn/domain/usecases/watch_turn_use_case.dart';

part 'turn_command.dart';
part 'turn_event.dart';
part 'turn_state.dart';

/// S6 · Ожидание разбора (SPEC модуля 04 §5).
///
/// - Поллинг — подписка на [WatchTurnUseCase]; события стрима приходят
///   обратно в блок как [TurnPollReceived]. Подписка одна: новый ход,
///   «Повторить» и возврат из фона просто перезапускают её, а пауза —
///   отменяет, и в фоне запросов нет.
/// - Уход с экрана ход не отменяет: его судьбу решает бэкенд, а человек
///   возвращается к идущему ходу по `active_turn_id` (фича дел).
/// - «Отменить» — без диалога. Ход успел закончиться — ведём на результат,
///   а не на дело: иначе человек теряет готовый план.
/// - «Повторить сейчас» — отмена плюс новый ход с тем же вводом
///   (`Turn.input` с сервера: черновик S5 стёрт после `202`).
class TurnBloc extends BaseBloc<TurnEvent, TurnState>
    with UiCommands<TurnCommand> {
  TurnBloc({
    required TurnTarget target,
    required this._watchTurn,
    required this._cancelTurn,
    required this._restartTurn,
  }) : super(TurnState(target: target)) {
    on<TurnWatchRequested>(_onWatchRequested);
    on<TurnPollReceived>(_onPollReceived);
    on<TurnPollFailed>(_onPollFailed);
    on<TurnPaused>(_onPaused);
    on<TurnResumed>(_onResumed);
    // Нажатие повторно не обрабатывается, пока идёт запрос: два запроса
    // отмены или два новых хода подряд — не то, чего хотел человек.
    on<TurnCancelTapped>(_onCancelTapped, transformer: droppable());
    on<TurnRetryTapped>(_onRetryTapped, transformer: droppable());
    on<TurnRetryNowTapped>(_onRetryNowTapped, transformer: droppable());
    on<TurnWaitTapped>(_onWaitTapped);
    on<TurnBackToCaseTapped>(_onBackToCaseTapped);
  }

  final WatchTurnUseCase _watchTurn;
  final CancelTurnUseCase _cancelTurn;
  final RestartTurnUseCase _restartTurn;

  StreamSubscription<TurnPollEvent>? _poll;

  /// Запустить (или перезапустить) поллинг: первый `GET` уходит сразу.
  void _onWatchRequested(TurnWatchRequested event, Emitter<TurnState> emit) {
    emit(
      state.copyWith(
        phase: TurnPhase.waiting,
        isPaused: false,
        clearError: true,
      ),
    );
    _listenTurn();
  }

  void _listenTurn() {
    unawaited(_poll?.cancel());
    _poll = _watchTurn(state.target).listen(
      (event) => add(TurnPollReceived(event)),
      onError: (Object error, StackTrace stackTrace) =>
          add(TurnPollFailed(error, stackTrace)),
    );
  }

  void _onPollReceived(TurnPollReceived event, Emitter<TurnState> emit) {
    switch (event.event) {
      case TurnProgress(:final snapshot, :final isSlow):
        emit(
          state.copyWith(
            phase: isSlow ? TurnPhase.slow : TurnPhase.waiting,
            input: snapshot.turn.input,
            clearError: true,
          ),
        );
      case TurnFinished(:final turn):
        _onTurnFinished(turn, emit);
      case TurnConnectionLost():
        emit(state.toError(TurnErrorKind.connection));
      case TurnMissing():
        emit(state.toError(TurnErrorKind.missing));
    }
  }

  /// Ход закончился: `failed` — ошибка с «Повторить», отменённый — на дело,
  /// остальное — на результат.
  void _onTurnFinished(Turn turn, Emitter<TurnState> emit) {
    switch (turn.status) {
      case TurnStatus.failed:
        // Ввод запоминается: «Повторить» запускает ход с тем же текстом.
        emit(state.copyWith(input: turn.input).toError(TurnErrorKind.failed));
      case TurnStatus.cancelled:
        addUiCommand(const TurnOpenCaseCommand());
      // Незнакомый статус не `processing`, значит ход кончился: ведём
      // на результат, там экран разберётся по перечитанному делу.
      case TurnStatus.ready:
      case TurnStatus.stop:
      case TurnStatus.needInfo:
      case TurnStatus.processing:
      case TurnStatus.unknown:
        addUiCommand(
          TurnOpenResultCommand(turnId: turn.id, status: turn.status),
        );
    }
  }

  /// Стрим поллинга упал — это не ошибка хода, а баг или истёкшая сессия
  /// (её разбирают `AuthInterceptor` и `SessionExpiredHandler`).
  void _onPollFailed(TurnPollFailed event, Emitter<TurnState> emit) =>
      onError(event.error, event.stackTrace);

  /// Ушли в фон: подписка снимается, запросов нет.
  void _onPaused(TurnPaused event, Emitter<TurnState> emit) {
    unawaited(_poll?.cancel());
    _poll = null;
    emit(state.copyWith(isPaused: true));
  }

  /// Вернулись: `GET` идёт сразу, а не через интервал. На экране ошибки
  /// поллинг сам не возобновляется — там решает человек.
  void _onResumed(TurnResumed event, Emitter<TurnState> emit) {
    if (!state.isPaused) return;

    if (state.phase == TurnPhase.error) {
      emit(state.copyWith(isPaused: false));

      return;
    }

    add(const TurnWatchRequested());
  }

  /// «Отменить» — без диалога (так в макете). Нет сети — тост, остаёмся
  /// на экране: поллинг идёт, ход жив.
  Future<void> _onCancelTapped(
    TurnCancelTapped event,
    Emitter<TurnState> emit,
  ) async {
    emit(state.copyWith(isBusy: true));
    final result = await _cancelTurn(state.target);
    if (isClosed) return;

    emit(state.copyWith(isBusy: false));
    result.fold(onSuccess: _onCancelOutcome, onFailure: _onFailure);
  }

  void _onCancelOutcome(CancelOutcome outcome) {
    switch (outcome) {
      case TurnCancelled():
        addUiCommand(const TurnOpenCaseCommand());
      // Гонка отмены и готовности: план уже есть, и его надо показать.
      case TurnAlreadyFinished(:final status):
        addUiCommand(
          TurnOpenResultCommand(turnId: state.target.turnId, status: status),
        );
    }
  }

  /// «Повторить» на ошибке: нет связи — тот же ход, упавший ход — новый.
  Future<void> _onRetryTapped(
    TurnRetryTapped event,
    Emitter<TurnState> emit,
  ) async {
    switch (state.errorKind) {
      case TurnErrorKind.connection:
        add(const TurnWatchRequested());
      case TurnErrorKind.failed:
      case TurnErrorKind.restartFailed:
        await _restart(emit);
      // Хода нет — повторять нечего, кнопки на экране тоже нет.
      case TurnErrorKind.missing:
      case null:
        break;
    }
  }

  /// «Повторить сейчас» на S6-slow: отменить идущий ход и запустить новый
  /// с тем же вводом. Ход успел закончиться — ведём на результат.
  Future<void> _onRetryNowTapped(
    TurnRetryNowTapped event,
    Emitter<TurnState> emit,
  ) async {
    emit(state.copyWith(isBusy: true));
    final result = await _cancelTurn(state.target);
    if (isClosed) return;

    // Отмена здесь —половина шага повтора: на дело она не уводит, в отличие
    // от «Отменить». Ход успел закончиться — ведём на результат.
    final isCancelled = result.fold(
      onSuccess: (outcome) => switch (outcome) {
        TurnCancelled() => true,
        TurnAlreadyFinished(:final status) => _openResult(status),
      },
      onFailure: (failure) {
        _onFailure(failure);

        return false;
      },
    );

    emit(state.copyWith(isBusy: false));
    if (isCancelled) await _restart(emit);
  }

  /// Результат готов — уводим на него; повторять уже нечего.
  bool _openResult(TurnStatus status) {
    addUiCommand(
      TurnOpenResultCommand(turnId: state.target.turnId, status: status),
    );

    return false;
  }

  /// Новый ход с вводом прошлого — ситуацией или ответами. Ввода нет (первый
  /// ответ ещё не пришёл) или клиент его не знает — повторять нечем,
  /// остаётся «Вернуться к делу». Текст стёрт (D72) — к делу: там «Ситуация
  /// изменилась» открывает S5 с пустым полем.
  Future<void> _restart(Emitter<TurnState> emit) async {
    final input = state.input;
    if (input is ErasedMessageTurnInput) {
      addUiCommand(const TurnOpenCaseCommand());

      return;
    }
    if (input == null || input is UnsupportedTurnInput) {
      emit(state.toError(TurnErrorKind.missing));

      return;
    }

    emit(state.copyWith(isBusy: true));
    final result = await _restartTurn(
      RestartTurnParams(caseId: state.target.caseId, input: input),
    );
    if (isClosed) return;

    emit(state.copyWith(isBusy: false));
    result.fold(
      onSuccess: (turnId) {
        emit(state.copyWith(target: state.target.withTurn(turnId)));
        add(const TurnWatchRequested());
      },
      onFailure: (failure) {
        // Ход отменён, а новый не создался: на экране ошибка, «Повторить»
        // пробует создать ход снова — ввод прошлого хода уже в состоянии.
        emit(state.toError(TurnErrorKind.restartFailed));
        _onFailure(failure);
      },
    );
  }

  void _onWaitTapped(TurnWaitTapped event, Emitter<TurnState> emit) =>
      addUiCommand(const TurnOpenCaseCommand());

  void _onBackToCaseTapped(
    TurnBackToCaseTapped event,
    Emitter<TurnState> emit,
  ) => addUiCommand(const TurnOpenCaseCommand());

  /// Ошибки действий (отмена, повтор): сеть — тост, остальное — «что-то
  /// пошло не так». 401 разбирают `AuthInterceptor` и `SessionExpiredHandler`.
  void _onFailure(AppFailure failure) {
    switch (failure) {
      case NoConnectionFailure():
        addUiCommand(const TurnNoConnectionCommand());
      case UnauthorizedFailure() || RequestCancelledFailure():
        break;
      // Хода или дела нет — на экране ждать больше нечего.
      case TurnNotFoundFailure():
        addUiCommand(const TurnOpenCaseCommand());
      case CaseArchivedFailure():
        addUiCommand(const TurnCaseArchivedCommand());
      default:
        addUiCommand(const TurnSomethingWentWrongCommand());
    }
  }

  @override
  Future<void> close() {
    unawaited(_poll?.cancel());

    return super.close();
  }
}
