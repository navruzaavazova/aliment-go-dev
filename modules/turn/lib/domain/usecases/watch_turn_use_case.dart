import 'dart:async';

import 'package:case_data/case_data.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:turn/domain/entities/turn_poll_event.dart';
import 'package:turn/domain/entities/turn_target.dart';
import 'package:turn/domain/turn_polling.dart';

/// Поллинг хода для S6: `GET` сразу, дальше каждые [TurnPolling.interval],
/// пока ход в `processing`.
///
/// Логика ожидания живёт здесь, а не в блоке: её проверяет `fake_async`
/// без виджетов (паузу двигает `elapse`), а «Повторить» и новый `turn_id` —
/// это просто новая подписка.
///
/// Цикл собран на `StreamController`, а не на `async*`: отмена подписки
/// должна останавливать поллинг сразу. Генератор продолжил бы выполняться
/// до следующего `yield` и успевал сделать ещё один запрос — на каждом
/// сворачивании приложения лишний.
///
/// Когда ход умер, решает бэкенд (`failed` по его дедлайну) — клиент свой
/// поллинг по таймеру не бросает.
class WatchTurnUseCase {
  const WatchTurnUseCase({required this._repository});

  final TurnRepository _repository;

  Stream<TurnPollEvent> call(TurnTarget target) {
    late final StreamController<TurnPollEvent> controller;
    var isCancelled = false;

    // Пауза между запросами — таймер, а не `Future.delayed`: отмена подписки
    // должна гасить и его, иначе после ухода с экрана ещё две секунды висит
    // ничей таймер (а в тестах он роняет проверку «нет висящих таймеров»).
    Timer? pause;
    Completer<void>? waiting;

    Future<void> delay(Duration duration) {
      final completer = Completer<void>();
      waiting = completer;
      pause = Timer(duration, () {
        if (!completer.isCompleted) completer.complete();
      });

      return completer.future;
    }

    Future<void> poll() async {
      var consecutiveErrors = 0;

      while (!isCancelled) {
        final TurnSnapshot snapshot;

        try {
          snapshot = await _repository.getTurn(
            caseId: target.caseId,
            turnId: target.turnId,
          );
        } on TurnNotFoundFailure {
          _finish(controller, isCancelled, const TurnMissing());

          return;
        } on UnauthorizedFailure catch (failure, stackTrace) {
          // Истёкшая сессия — общий поток приложения, не ошибка хода.
          _fail(controller, isCancelled, failure, stackTrace);

          return;
        } on UpgradeRequiredFailure catch (failure, stackTrace) {
          // Нужно обновить приложение (D70): дальше любой запрос — тот же
          // `426`, поллить под блоком обновления незачем.
          _fail(controller, isCancelled, failure, stackTrace);

          return;
        } on AppFailure {
          // Сеть моргнула или сервер ответил ошибкой: ход на сервере жив,
          // следующий запрос его застанет. Видимой ошибка становится, только
          // когда не отвечают подряд.
          consecutiveErrors++;

          if (consecutiveErrors >= TurnPolling.maxConsecutiveErrors) {
            _finish(controller, isCancelled, const TurnConnectionLost());

            return;
          }

          await delay(TurnPolling.interval);
          continue;
        }

        if (isCancelled) return;
        consecutiveErrors = 0;

        if (!snapshot.turn.isProcessing) {
          _finish(controller, isCancelled, TurnFinished(snapshot.turn));

          return;
        }

        controller.add(
          TurnProgress(
            snapshot: snapshot,
            isSlow: snapshot.elapsed >= TurnPolling.slowThreshold,
          ),
        );

        await delay(TurnPolling.interval);
      }
    }

    controller = StreamController<TurnPollEvent>(
      onListen: () => poll().ignore(),
      onCancel: () {
        isCancelled = true;
        pause?.cancel();
        // Разбудить цикл, чтобы он увидел отмену и вышел, а не остался
        // висеть на паузе, которой уже никто не дождётся.
        final completer = waiting;
        if (completer != null && !completer.isCompleted) completer.complete();
      },
    );

    return controller.stream;
  }

  /// Последнее событие и закрытие стрима — если его ещё слушают.
  void _finish(
    StreamController<TurnPollEvent> controller,
    bool isCancelled,
    TurnPollEvent event,
  ) {
    if (isCancelled) return;

    controller
      ..add(event)
      ..close().ignore();
  }

  /// Ошибка, которую разбирает не экран хода, а приложение, — и закрытие.
  void _fail(
    StreamController<TurnPollEvent> controller,
    bool isCancelled,
    AppFailure failure,
    StackTrace stackTrace,
  ) {
    if (isCancelled) return;

    controller
      ..addError(failure, stackTrace)
      ..close().ignore();
  }
}
