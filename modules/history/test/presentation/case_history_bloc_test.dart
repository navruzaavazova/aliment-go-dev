import 'dart:async';

import 'package:case_data/case_data.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:history/domain/usecases/load_case_history_use_case.dart';
import 'package:history/presentation/bloc/case_history_bloc.dart';
import 'package:mocktail/mocktail.dart';

import '../support/history_fixture.dart';
import '../support/history_harness.dart';

void main() {
  late MockLoadCaseHistory load;

  setUpAll(
    () => registerFallbackValue(
      const LoadCaseHistoryParams(caseId: HistoryFixture.caseId),
    ),
  );

  setUp(() => load = MockLoadCaseHistory());

  CaseHistoryBloc build() =>
      CaseHistoryBloc(target: HistoryHarness.target, load: load);

  void whenPages({AppFailure? moreFailure}) =>
      when(() => load(any())).thenAnswer((invocation) async {
        final params =
            invocation.positionalArguments.single as LoadCaseHistoryParams;
        if (params.cursor == null) {
          return Result.success(
            HistoryFixture.chunk(HistoryFixture.firstPage, nextCursor: 'page2'),
          );
        }
        final failure = moreFailure;
        if (failure != null) return Result.failure(failure);

        return Result.success(HistoryFixture.chunk(HistoryFixture.secondPage));
      });

  Future<CaseHistoryBloc> loaded() async {
    whenPages();
    final bloc = build()..add(const CaseHistoryRequested());
    await pumpEventQueue();

    return bloc;
  }

  List<CaseHistoryCommand> record(CaseHistoryBloc bloc) {
    final commands = <CaseHistoryCommand>[];
    bloc.uiCommandsStream.listen(commands.add);

    return commands;
  }

  group('загрузка', () {
    test('первая страница — лента с курсором и каталогом', () async {
      final bloc = await loaded();

      expect(bloc.state.phase, CaseHistoryPhase.list);
      expect(bloc.state.items, HistoryFixture.firstPage);
      expect(bloc.state.hasMore, isTrue);
      expect(bloc.state.catalog, HistoryFixture.catalog);
      expect(bloc.state.isDraft, isFalse);
      await bloc.close();
    });

    for (final (String name, AppFailure failure, CaseHistoryError error)
        in <(String, AppFailure, CaseHistoryError)>[
          ('нет сети', const NoConnectionFailure(), CaseHistoryError.offline),
          (
            '5xx',
            const ServerFailure<Object>(statusCode: 500, model: 'boom'),
            CaseHistoryError.server,
          ),
          ('404', const CaseNotFoundFailure(), CaseHistoryError.notFound),
        ]) {
      test('$name — ошибка $error', () async {
        when(() => load(any()))
            .thenAnswer((_) async => Result.failure(failure));
        final bloc = build()..add(const CaseHistoryRequested());
        await pumpEventQueue();

        expect(bloc.state.phase, CaseHistoryPhase.error);
        expect(bloc.state.error, error);
        await bloc.close();
      });
    }

    test('401 — экран не меняется: его разбирает сессия', () async {
      when(() => load(any())).thenAnswer(
        (_) async => const Result.failure(UnauthorizedFailure(statusCode: 401)),
      );
      final bloc = build()..add(const CaseHistoryRequested());
      await pumpEventQueue();

      expect(bloc.state.phase, CaseHistoryPhase.loading);
      await bloc.close();
    });
  });

  group('следующая страница', () {
    test('дописывается к ленте, курсора больше нет', () async {
      final bloc = await loaded();

      bloc.add(const CaseHistoryMoreRequested());
      await pumpEventQueue();

      expect(bloc.state.items, [
        ...HistoryFixture.firstPage,
        ...HistoryFixture.secondPage,
      ]);
      expect(bloc.state.hasMore, isFalse);
      expect(bloc.state.more, CaseHistoryMore.idle);
      verify(
        () => load(
          const LoadCaseHistoryParams(
            caseId: HistoryFixture.caseId,
            cursor: 'page2',
          ),
        ),
      ).called(1);
      await bloc.close();
    });

    test('без курсора запроса нет', () async {
      final bloc = await loaded();
      bloc.add(const CaseHistoryMoreRequested());
      await pumpEventQueue();
      clearInteractions(load);

      bloc.add(const CaseHistoryMoreRequested());
      await pumpEventQueue();

      verifyNever(() => load(any()));
      await bloc.close();
    });

    test('не догрузилась — показанное остаётся, «Повторить»', () async {
      whenPages(moreFailure: const NoConnectionFailure());
      final bloc = build()..add(const CaseHistoryRequested());
      await pumpEventQueue();

      bloc.add(const CaseHistoryMoreRequested());
      await pumpEventQueue();

      expect(bloc.state.phase, CaseHistoryPhase.list);
      expect(bloc.state.items, HistoryFixture.firstPage);
      expect(bloc.state.more, CaseHistoryMore.failed);
      await bloc.close();
    });

    test('дело удалили, пока листали, — «Дело не найдено»', () async {
      whenPages(moreFailure: const CaseNotFoundFailure());
      final bloc = build()..add(const CaseHistoryRequested());
      await pumpEventQueue();

      bloc.add(const CaseHistoryMoreRequested());
      await pumpEventQueue();

      expect(bloc.state.phase, CaseHistoryPhase.error);
      expect(bloc.state.error, CaseHistoryError.notFound);
      await bloc.close();
    });

    test('пока грузится — повторный запрос не уходит', () async {
      final more = Completer<Result<AppFailure, CaseHistoryChunk>>();
      when(() => load(any())).thenAnswer((invocation) {
        final params =
            invocation.positionalArguments.single as LoadCaseHistoryParams;

        return params.cursor == null
            ? Future.value(
                Result.success(
                  HistoryFixture.chunk(
                    HistoryFixture.firstPage,
                    nextCursor: 'page2',
                  ),
                ),
              )
            : more.future;
      });
      final bloc = build()..add(const CaseHistoryRequested());
      await pumpEventQueue();

      bloc
        ..add(const CaseHistoryMoreRequested())
        ..add(const CaseHistoryMoreRequested());
      await pumpEventQueue();
      more.complete(
        Result.success(HistoryFixture.chunk(HistoryFixture.secondPage)),
      );
      await pumpEventQueue();

      verify(
        () => load(
          const LoadCaseHistoryParams(
            caseId: HistoryFixture.caseId,
            cursor: 'page2',
          ),
        ),
      ).called(1);
      await bloc.close();
    });
  });

  group('действия', () {
    test('текущая версия — S8 по её ходу', () async {
      final bloc = await loaded();
      final commands = record(bloc);

      bloc.add(const CaseHistoryPlanTapped('ev-plan-2'));
      await pumpEventQueue();

      expect(
        (commands.single as CaseHistoryOpenCurrentPlanCommand).turnId,
        'mock-ready-v2',
      );
      await bloc.close();
    });

    test('прежняя версия — S8 в архиве с ходом текущей', () async {
      final bloc = await loaded();
      final commands = record(bloc);

      bloc.add(const CaseHistoryPlanTapped('ev-plan-1'));
      await pumpEventQueue();

      final command = commands.single as CaseHistoryOpenPlanVersionCommand;
      expect(command.version, 1);
      expect(command.currentTurnId, 'mock-ready-v2');
      await bloc.close();
    });

    test('текущей версии нет в журнале — S8 в архиве без хода', () async {
      when(() => load(any())).thenAnswer(
        (_) async => Result.success(
          HistoryFixture.chunk([
            HistoryPlanVersion(
              id: 'ev-plan-1',
              at: HistoryFixture.today,
              version: 1,
              turnId: 'mock-ready',
              stepsCount: 5,
              documentsCount: 8,
              isCurrent: false,
            ),
            HistoryFixture.created,
          ]),
        ),
      );
      final bloc = build()..add(const CaseHistoryRequested());
      await pumpEventQueue();
      final commands = record(bloc);

      bloc.add(const CaseHistoryPlanTapped('ev-plan-1'));
      await pumpEventQueue();

      final command = commands.single as CaseHistoryOpenPlanVersionCommand;
      expect(command.version, 1);
      expect(command.currentTurnId, isNull);
      await bloc.close();
    });

    test('подача и ответ — «Мои подачи» с названием дела', () async {
      final bloc = await loaded();
      final commands = record(bloc);

      bloc.add(const CaseHistorySubmissionsTapped());
      await pumpEventQueue();

      final command = commands.single as CaseHistoryOpenSubmissionsCommand;
      expect(command.caseTitle, HistoryFixture.caseTitle);
      expect(command.turnId, 'mock-ready-v2');
      await bloc.close();
    });
  });
}
