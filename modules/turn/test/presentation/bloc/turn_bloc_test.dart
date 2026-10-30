import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:case_data/case_data.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:turn/domain/entities/cancel_outcome.dart';
import 'package:turn/domain/entities/turn_poll_event.dart';
import 'package:turn/domain/entities/turn_target.dart';
import 'package:turn/domain/usecases/cancel_turn_use_case.dart';
import 'package:turn/domain/usecases/restart_turn_use_case.dart';
import 'package:turn/domain/usecases/watch_turn_use_case.dart';
import 'package:turn/presentation/bloc/turn_bloc.dart';

class _MockWatchTurn extends Mock implements WatchTurnUseCase {}

class _MockCancelTurn extends Mock implements CancelTurnUseCase {}

class _MockRestartTurn extends Mock implements RestartTurnUseCase {}

void main() {
  late _MockWatchTurn watchTurn;
  late _MockCancelTurn cancelTurn;
  late _MockRestartTurn restartTurn;

  const target = TurnTarget(caseId: 'case-1', turnId: 'turn-1');
  const message = MessageTurnInput('Пристав бездействует');
  const answers = AnswersTurnInput([
    QuestionAnswer(questionId: 'q5_1', value: StringAnswerValue('unknown')),
  ]);
  final createdAt = DateTime.utc(2026, 9, 19, 10);

  setUpAll(() {
    registerFallbackValue(target);
    registerFallbackValue(
      const RestartTurnParams(caseId: 'case-1', input: message),
    );
  });

  setUp(() {
    watchTurn = _MockWatchTurn();
    cancelTurn = _MockCancelTurn();
    restartTurn = _MockRestartTurn();
  });

  Turn turn({TurnStatus status = TurnStatus.processing, TurnInput? input}) =>
      Turn(
        id: target.turnId,
        caseId: target.caseId,
        status: status,
        input: input ?? message,
        createdAt: createdAt,
      );

  TurnProgress progress({bool isSlow = false}) => TurnProgress(
    snapshot: TurnSnapshot(turn: turn(), serverNow: createdAt),
    isSlow: isSlow,
  );

  TurnBloc build() => TurnBloc(
    target: target,
    watchTurn: watchTurn,
    cancelTurn: cancelTurn,
    restartTurn: restartTurn,
  );

  void whenWatch(List<TurnPollEvent> events) =>
      when(() => watchTurn(any()))
          .thenAnswer((_) => Stream.fromIterable(events));

  /// Разный ответ на каждый запуск поллинга: первый ход и новый после
  /// повтора — это две разные подписки.
  void whenWatchRuns(List<List<TurnPollEvent>> runs) {
    var run = 0;
    when(() => watchTurn(any())).thenAnswer(
      (_) => Stream<TurnPollEvent>.fromIterable(
        run < runs.length ? runs[run++] : const <TurnPollEvent>[],
      ),
    );
  }

  /// Поллинг, который сам ничего не отдаёт, — когда проверяются действия.
  void whenWatchSilent() =>
      when(() => watchTurn(any()))
          .thenAnswer((_) => const Stream<TurnPollEvent>.empty());

  When<FutureOr<Result<AppFailure, CancelOutcome>>> whenCancel() =>
      when(() => cancelTurn(any()));

  When<FutureOr<Result<AppFailure, String>>> whenRestart() =>
      when(() => restartTurn(any()));

  List<TurnCommand> commandsOf(TurnBloc bloc) {
    final commands = <TurnCommand>[];
    bloc.uiCommandsStream.listen(commands.add);

    return commands;
  }

  group('поллинг', () {
    blocTest<TurnBloc, TurnState>(
      'ход идёт — ожидание; порог пройден — «дольше обычного»',
      setUp: () => whenWatch([progress(), progress(isSlow: true)]),
      build: build,
      act: (bloc) => bloc.add(const TurnWatchRequested()),
      expect: () => <TurnState>[
        const TurnState(target: target),
        const TurnState(target: target, input: message),
        const TurnState(target: target, phase: TurnPhase.slow, input: message),
      ],
    );

    blocTest<TurnBloc, TurnState>(
      'связь потеряна — ошибка с «Повторить»',
      setUp: () => whenWatch([progress(), const TurnConnectionLost()]),
      build: build,
      act: (bloc) => bloc.add(const TurnWatchRequested()),
      verify: (bloc) {
        expect(bloc.state.phase, TurnPhase.error);
        expect(bloc.state.errorKind, TurnErrorKind.connection);
        expect(bloc.state.canRetry, isTrue);
      },
    );

    blocTest<TurnBloc, TurnState>(
      '404 — ошибка без «Повторить»',
      setUp: () => whenWatch([const TurnMissing()]),
      build: build,
      act: (bloc) => bloc.add(const TurnWatchRequested()),
      verify: (bloc) {
        expect(bloc.state.errorKind, TurnErrorKind.missing);
        expect(bloc.state.canRetry, isFalse);
      },
    );

    blocTest<TurnBloc, TurnState>(
      'ход упал — ошибка с «Повторить» и вводом для повтора',
      setUp: () => whenWatch([TurnFinished(turn(status: TurnStatus.failed))]),
      build: build,
      act: (bloc) => bloc.add(const TurnWatchRequested()),
      verify: (bloc) {
        expect(bloc.state.errorKind, TurnErrorKind.failed);
        expect(bloc.state.input, message);
      },
    );

    for (final status in <TurnStatus>[
      TurnStatus.ready,
      TurnStatus.stop,
      TurnStatus.needInfo,
      TurnStatus.unknown,
    ]) {
      test('итог ${status.name} — команда на результат', () async {
        whenWatch([TurnFinished(turn(status: status))]);
        final bloc = build();
        final commands = commandsOf(bloc);

        bloc.add(const TurnWatchRequested());
        await pumpEventQueue();

        final command = commands.single as TurnOpenResultCommand;
        expect(command.status, status);
        expect(command.turnId, 'turn-1');
        await bloc.close();
      });
    }

    test('ход отменён на сервере — на дело', () async {
      whenWatch([TurnFinished(turn(status: TurnStatus.cancelled))]);
      final bloc = build();
      final commands = commandsOf(bloc);

      bloc.add(const TurnWatchRequested());
      await pumpEventQueue();

      expect(commands.single, isA<TurnOpenCaseCommand>());
      await bloc.close();
    });
  });

  group('фон', () {
    blocTest<TurnBloc, TurnState>(
      'пауза снимает подписку, возврат — запрос сразу',
      setUp: whenWatchSilent,
      build: build,
      act: (bloc) async {
        bloc.add(const TurnWatchRequested());
        await pumpEventQueue();
        bloc.add(const TurnPaused());
        await pumpEventQueue();
        bloc.add(const TurnResumed());
      },
      verify: (bloc) {
        expect(bloc.state.isPaused, isFalse);
        // Два запуска поллинга: первый и после возврата.
        verify(() => watchTurn(target)).called(2);
      },
    );

    blocTest<TurnBloc, TurnState>(
      'ответ, пришедший после паузы, на экран не попадает',
      setUp: () {
        final controller = StreamController<TurnPollEvent>();
        addTearDown(() => unawaited(controller.close()));
        when(() => watchTurn(any())).thenAnswer((_) => controller.stream);
      },
      build: build,
      act: (bloc) async {
        bloc.add(const TurnWatchRequested());
        await pumpEventQueue();
        bloc.add(const TurnPaused());
      },
      verify: (bloc) => expect(bloc.state.phase, TurnPhase.waiting),
    );

    blocTest<TurnBloc, TurnState>(
      'на экране ошибки возврат из фона поллинг не возобновляет',
      setUp: () => whenWatch([const TurnConnectionLost()]),
      build: build,
      act: (bloc) async {
        bloc.add(const TurnWatchRequested());
        await pumpEventQueue();
        bloc
          ..add(const TurnPaused())
          ..add(const TurnResumed());
        await pumpEventQueue();
      },
      verify: (bloc) {
        expect(bloc.state.phase, TurnPhase.error);
        verify(() => watchTurn(target)).called(1);
      },
    );
  });

  group('отмена', () {
    test('отменён — на дело', () async {
      whenWatchSilent();
      whenCancel().thenAnswer(
        (_) async =>
            Result.success(TurnCancelled(turn(status: TurnStatus.cancelled))),
      );
      final bloc = build();
      final commands = commandsOf(bloc);

      bloc.add(const TurnCancelTapped());
      await pumpEventQueue();

      expect(commands.single, isA<TurnOpenCaseCommand>());
      await bloc.close();
    });

    test('ход успел закончиться — на результат, а не на дело', () async {
      whenWatchSilent();
      whenCancel().thenAnswer(
        (_) async =>
            const Result.success(TurnAlreadyFinished(TurnStatus.ready)),
      );
      final bloc = build();
      final commands = commandsOf(bloc);

      bloc.add(const TurnCancelTapped());
      await pumpEventQueue();

      final command = commands.single as TurnOpenResultCommand;
      expect(command.status, TurnStatus.ready);
      // Результат того хода, за которым следил экран.
      expect(command.turnId, 'turn-1');
      await bloc.close();
    });

    test('нет сети — тост, остаёмся на экране', () async {
      whenWatchSilent();
      whenCancel().thenAnswer(
        (_) async => const Result.failure(NoConnectionFailure()),
      );
      final bloc = build();
      final commands = commandsOf(bloc);

      bloc.add(const TurnCancelTapped());
      await pumpEventQueue();

      expect(commands.single, isA<TurnNoConnectionCommand>());
      expect(bloc.state.phase, TurnPhase.waiting);
      expect(bloc.state.isBusy, isFalse);
      await bloc.close();
    });
  });

  group('повтор', () {
    blocTest<TurnBloc, TurnState>(
      'нет связи — «Повторить» возобновляет поллинг того же хода',
      setUp: () => whenWatch([const TurnConnectionLost()]),
      build: build,
      act: (bloc) async {
        bloc.add(const TurnWatchRequested());
        await pumpEventQueue();
        bloc.add(const TurnRetryTapped());
        await pumpEventQueue();
      },
      verify: (bloc) {
        verify(() => watchTurn(target)).called(2);
        verifyNever(() => restartTurn(any()));
      },
    );

    test('повтор, а дело завершили (409) — тост и к делу (Д-112)', () async {
      whenWatch([TurnFinished(turn(status: TurnStatus.failed))]);
      whenRestart().thenAnswer(
        (_) async =>
            const Result<AppFailure, String>.failure(CaseArchivedFailure()),
      );
      final bloc = build();
      final commands = commandsOf(bloc);

      bloc.add(const TurnWatchRequested());
      await pumpEventQueue();
      bloc.add(const TurnRetryTapped());
      await pumpEventQueue();

      expect(commands.last, isA<TurnCaseArchivedCommand>());
      await bloc.close();
    });

    blocTest<TurnBloc, TurnState>(
      'ход упал — «Повторить» создаёт новый ход и поллит его',
      setUp: () {
        // Первый ход упал, новый после повтора идёт.
        whenWatchRuns([
          [TurnFinished(turn(status: TurnStatus.failed))],
          [progress()],
        ]);
        whenRestart().thenAnswer((_) async => const Result.success('turn-2'));
      },
      build: build,
      act: (bloc) async {
        bloc.add(const TurnWatchRequested());
        await pumpEventQueue();
        bloc.add(const TurnRetryTapped());
        await pumpEventQueue();
      },
      verify: (bloc) {
        expect(bloc.state.target.turnId, 'turn-2');
        expect(bloc.state.phase, TurnPhase.waiting);
        verify(
          () => restartTurn(
            const RestartTurnParams(caseId: 'case-1', input: message),
          ),
        ).called(1);
      },
    );

    blocTest<TurnBloc, TurnState>(
      'ход с ответами повторяется теми же ответами',
      setUp: () {
        whenWatchRuns([
          [TurnFinished(turn(status: TurnStatus.failed, input: answers))],
          [progress()],
        ]);
        whenRestart().thenAnswer(
          (_) async => const Result<AppFailure, String>.success('turn-2'),
        );
      },
      build: build,
      act: (bloc) async {
        bloc.add(const TurnWatchRequested());
        await pumpEventQueue();
        bloc.add(const TurnRetryTapped());
        await pumpEventQueue();
      },
      verify: (bloc) {
        expect(bloc.state.target.turnId, 'turn-2');
        verify(
          () => restartTurn(
            const RestartTurnParams(caseId: 'case-1', input: answers),
          ),
        ).called(1);
      },
    );

    blocTest<TurnBloc, TurnState>(
      'незнакомый ввод повторить нечем — остаётся только выход к делу',
      setUp: () => whenWatch([
        TurnFinished(
          turn(status: TurnStatus.failed, input: const UnsupportedTurnInput()),
        ),
      ]),
      build: build,
      act: (bloc) async {
        bloc.add(const TurnWatchRequested());
        await pumpEventQueue();
        bloc.add(const TurnRetryTapped());
        await pumpEventQueue();
      },
      verify: (bloc) {
        expect(bloc.state.errorKind, TurnErrorKind.missing);
        expect(bloc.state.canRetry, isFalse);
        verifyNever(() => restartTurn(any()));
      },
    );

    test(
      'текст хода стёрт (D72) — «Повторить» ведёт к делу, хода нет',
      () async {
        whenWatch([
          TurnFinished(
            turn(
              status: TurnStatus.failed,
              input: const ErasedMessageTurnInput(),
            ),
          ),
        ]);
        final bloc = build();
        final commands = commandsOf(bloc);

        bloc.add(const TurnWatchRequested());
        await pumpEventQueue();
        bloc.add(const TurnRetryTapped());
        await pumpEventQueue();

        expect(bloc.state.errorKind, TurnErrorKind.failed);
        expect(commands.single, isA<TurnOpenCaseCommand>());
        verifyNever(() => restartTurn(any()));
        await bloc.close();
      },
    );

    blocTest<TurnBloc, TurnState>(
      '«Повторить сейчас»: отмена, потом новый ход',
      setUp: () {
        // Старый ход тянется, новый только запущен.
        whenWatchRuns([
          [progress(isSlow: true)],
          [progress()],
        ]);
        whenCancel().thenAnswer(
          (_) async =>
              Result.success(TurnCancelled(turn(status: TurnStatus.cancelled))),
        );
        whenRestart().thenAnswer((_) async => const Result.success('turn-2'));
      },
      build: build,
      act: (bloc) async {
        bloc.add(const TurnWatchRequested());
        await pumpEventQueue();
        bloc.add(const TurnRetryNowTapped());
        await pumpEventQueue();
      },
      verify: (bloc) {
        expect(bloc.state.target.turnId, 'turn-2');
        expect(bloc.state.phase, TurnPhase.waiting);
        verify(() => cancelTurn(target)).called(1);
        verify(() => restartTurn(any())).called(1);
      },
    );

    test('«Повторить сейчас»: ход успел закончиться — на результат', () async {
      whenWatch([progress(isSlow: true)]);
      whenCancel().thenAnswer(
        (_) async =>
            const Result.success(TurnAlreadyFinished(TurnStatus.needInfo)),
      );
      final bloc = build();
      final commands = commandsOf(bloc);

      bloc
        ..add(const TurnWatchRequested())
        ..add(const TurnRetryNowTapped());
      await pumpEventQueue();

      final command = commands.single as TurnOpenResultCommand;
      expect(command.status, TurnStatus.needInfo);
      // Результат того хода, за которым следил экран.
      expect(command.turnId, 'turn-1');
      verifyNever(() => restartTurn(any()));
      await bloc.close();
    });

    blocTest<TurnBloc, TurnState>(
      'отмена прошла, новый ход не создался — ошибка с «Повторить»',
      setUp: () {
        whenWatch([progress(isSlow: true)]);
        whenCancel().thenAnswer(
          (_) async =>
              Result.success(TurnCancelled(turn(status: TurnStatus.cancelled))),
        );
        whenRestart().thenAnswer(
          (_) async => const Result.failure(NoConnectionFailure()),
        );
      },
      build: build,
      act: (bloc) async {
        bloc.add(const TurnWatchRequested());
        await pumpEventQueue();
        bloc.add(const TurnRetryNowTapped());
        await pumpEventQueue();
      },
      verify: (bloc) {
        expect(bloc.state.errorKind, TurnErrorKind.restartFailed);
        expect(bloc.state.canRetry, isTrue);
        expect(bloc.state.input, message);
      },
    );
  });

  group('выходы', () {
    test('«Ждать» и «Вернуться к делу» уводят на дело', () async {
      whenWatchSilent();
      final bloc = build();
      final commands = commandsOf(bloc);

      bloc
        ..add(const TurnWaitTapped())
        ..add(const TurnBackToCaseTapped());
      await pumpEventQueue();

      expect(commands, hasLength(2));
      expect(
        commands.every((command) => command is TurnOpenCaseCommand),
        isTrue,
      );
      verifyNever(() => cancelTurn(any()));
      await bloc.close();
    });
  });
}
