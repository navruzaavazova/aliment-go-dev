import 'dart:async';

import 'package:case_data/case_data.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:turn/domain/entities/turn_poll_event.dart';
import 'package:turn/domain/entities/turn_target.dart';
import 'package:turn/domain/turn_polling.dart';
import 'package:turn/domain/usecases/watch_turn_use_case.dart';

class _MockTurnRepository extends Mock implements TurnRepository {}

void main() {
  late _MockTurnRepository repository;
  late WatchTurnUseCase useCase;

  const target = TurnTarget(caseId: 'case-1', turnId: 'turn-1');
  final createdAt = DateTime.utc(2026, 9, 19, 10);

  setUp(() {
    repository = _MockTurnRepository();
    useCase = WatchTurnUseCase(repository: repository);
  });

  Turn turn({TurnStatus status = TurnStatus.processing}) => Turn(
    id: target.turnId,
    caseId: target.caseId,
    status: status,
    input: const MessageTurnInput('Пристав бездействует'),
    createdAt: createdAt,
  );

  TurnSnapshot snapshot({
    TurnStatus status = TurnStatus.processing,
    Duration elapsed = Duration.zero,
  }) => TurnSnapshot(
    turn: turn(status: status),
    serverNow: createdAt.add(elapsed),
  );

  When<Future<TurnSnapshot>> whenGet() => when(
    () => repository.getTurn(
      caseId: any(named: 'caseId'),
      turnId: any(named: 'turnId'),
    ),
  );

  /// Слушает поллинг под управляемым временем: `elapse` двигает часы,
  /// а собранные события проверяются после.
  List<TurnPollEvent> collect(
    void Function(FakeAsync async, List<TurnPollEvent> events) run,
  ) {
    final events = <TurnPollEvent>[];

    fakeAsync((async) {
      final subscription = useCase(target).listen(events.add);
      addTearDown(() => unawaited(subscription.cancel()));
      async.flushMicrotasks();
      run(async, events);
    });

    return events;
  }

  test('первый GET — сразу, дальше каждые 2 с', () {
    whenGet().thenAnswer((_) async => snapshot());

    final events = collect((async, collected) {
      expect(collected, hasLength(1), reason: 'первый запрос без ожидания');

      async.elapse(TurnPolling.interval);
      expect(collected, hasLength(2));

      async.elapse(TurnPolling.interval);
    });

    expect(events, hasLength(3));
    expect(events.whereType<TurnProgress>(), hasLength(3));
    expect(events.whereType<TurnProgress>().first.isSlow, isFalse);
  });

  test('порог «дольше обычного» — по серверному времени', () {
    whenGet().thenAnswer(
      (_) async => snapshot(elapsed: TurnPolling.slowThreshold),
    );

    final events = collect((async, _) => async.flushMicrotasks());

    expect(events.whereType<TurnProgress>().single.isSlow, isTrue);
  });

  test('возврат к старому ходу — isSlow с первого ответа', () {
    whenGet().thenAnswer(
      (_) async => snapshot(elapsed: const Duration(minutes: 5)),
    );

    final events = collect((async, _) => async.flushMicrotasks());

    expect(events.single, isA<TurnProgress>());
    expect((events.single as TurnProgress).isSlow, isTrue);
  });

  test('час на устройстве не влияет: ход идёт 10 с — порога нет', () {
    whenGet().thenAnswer(
      (_) async => snapshot(elapsed: const Duration(seconds: 10)),
    );

    final events = collect((async, _) => async.flushMicrotasks());

    expect((events.single as TurnProgress).isSlow, isFalse);
  });

  for (final status in <TurnStatus>[
    TurnStatus.ready,
    TurnStatus.needInfo,
    TurnStatus.stop,
    TurnStatus.failed,
    TurnStatus.cancelled,
  ]) {
    test('итог ${status.name} закрывает поллинг', () {
      whenGet().thenAnswer((_) async => snapshot(status: status));

      final events = collect(
        (async, _) => async.elapse(TurnPolling.interval * 3),
      );

      expect(events.single, TurnFinished(turn(status: status)));
      verify(
        () => repository.getTurn(caseId: target.caseId, turnId: target.turnId),
      ).called(1);
    });
  }

  test('две ошибки подряд не видны, успех сбрасывает счётчик', () {
    var calls = 0;
    whenGet().thenAnswer((_) async {
      calls++;
      if (calls <= 2) throw const NoConnectionFailure();

      return snapshot();
    });

    final events = collect(
      (async, _) => async.elapse(TurnPolling.interval * 3),
    );

    expect(events.whereType<TurnProgress>(), isNotEmpty);
    expect(events.whereType<TurnConnectionLost>(), isEmpty);
  });

  test('три ошибки подряд — связь потеряна, поллинг закрыт', () {
    whenGet().thenThrow(const NoConnectionFailure());

    final events = collect(
      (async, _) => async.elapse(TurnPolling.interval * 5),
    );

    expect(events.single, const TurnConnectionLost());
    verify(
      () => repository.getTurn(caseId: target.caseId, turnId: target.turnId),
    ).called(TurnPolling.maxConsecutiveErrors);
  });

  test('успех между ошибками обнуляет счётчик — ошибка не всплывает', () {
    var calls = 0;
    whenGet().thenAnswer((_) async {
      calls++;
      // Ошибка, ошибка, успех, ошибка, ошибка — подряд трёх нет.
      if (calls == 3) return snapshot();

      throw const NoConnectionFailure();
    });

    final events = collect(
      (async, _) => async.elapse(TurnPolling.interval * 4),
    );

    expect(events.whereType<TurnConnectionLost>(), isEmpty);
  });

  test('ошибка сервера считается как сетевая', () {
    whenGet().thenThrow(const NetworkInfraFailure(statusCode: 500));

    final events = collect(
      (async, _) => async.elapse(TurnPolling.interval * 5),
    );

    expect(events.single, const TurnConnectionLost());
  });

  test('404 — хода нет, поллинг закрыт сразу', () {
    whenGet().thenThrow(const TurnNotFoundFailure());

    final events = collect(
      (async, _) => async.elapse(TurnPolling.interval * 3),
    );

    expect(events.single, const TurnMissing());
    verify(
      () => repository.getTurn(caseId: target.caseId, turnId: target.turnId),
    ).called(1);
  });

  test('401 уходит наверх — это общий поток истёкшей сессии', () {
    whenGet().thenThrow(const UnauthorizedFailure(statusCode: 401));

    Object? error;
    fakeAsync((async) {
      final subscription = useCase(target)
          .listen((_) {}, onError: (Object e) => error = e);
      addTearDown(() => unawaited(subscription.cancel()));
      async.elapse(TurnPolling.interval);
    });

    expect(error, isA<UnauthorizedFailure>());
  });

  test('426 уходит наверх с первого раза, поллинг стоп (D70)', () {
    whenGet().thenThrow(const UpgradeRequiredFailure());

    Object? error;
    fakeAsync((async) {
      final subscription = useCase(target)
          .listen((_) {}, onError: (Object e) => error = e);
      addTearDown(() => unawaited(subscription.cancel()));
      async.elapse(TurnPolling.interval * 5);
    });

    expect(error, isA<UpgradeRequiredFailure>());
    verify(
      () => repository.getTurn(caseId: target.caseId, turnId: target.turnId),
    ).called(1);
  });

  test('отмена подписки останавливает цикл', () {
    whenGet().thenAnswer((_) async => snapshot());

    fakeAsync((async) {
      final subscription = useCase(target).listen((_) {});
      async.flushMicrotasks();
      unawaited(subscription.cancel());
      async.elapse(TurnPolling.interval * 5);
    });

    verify(
      () => repository.getTurn(caseId: target.caseId, turnId: target.turnId),
    ).called(1);
  });
}
