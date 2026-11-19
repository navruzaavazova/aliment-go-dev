import 'dart:async';

import 'package:case_data/case_data.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:history/domain/entities/history_document_place.dart';
import 'package:history/domain/usecases/load_case_history_use_case.dart';
import 'package:history/domain/usecases/resolve_history_document_use_case.dart';
import 'package:history/presentation/bloc/case_history_bloc.dart';
import 'package:mocktail/mocktail.dart';

import '../support/history_fixture.dart';
import '../support/history_harness.dart';

void main() {
  late MockLoadCaseHistory load;
  late MockResolveHistoryDocument resolveDocument;
  late MockLoadCurrentPlanTurn loadCurrentPlanTurn;

  setUpAll(() {
    registerFallbackValue(
      const LoadCaseHistoryParams(caseId: HistoryFixture.caseId),
    );
    registerFallbackValue(
      const ResolveHistoryDocumentParams(
        caseId: HistoryFixture.caseId,
        templateId: '',
      ),
    );
  });

  setUp(() {
    load = MockLoadCaseHistory();
    resolveDocument = MockResolveHistoryDocument();
    loadCurrentPlanTurn = MockLoadCurrentPlanTurn();
  });

  CaseHistoryBloc build() => CaseHistoryBloc(
    target: HistoryHarness.target,
    load: load,
    resolveDocument: resolveDocument,
    loadCurrentPlanTurn: loadCurrentPlanTurn,
  );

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

    test('событие пришло повторно — в ленте одно, с поздним at', () async {
      final later = HistoryDocumentsPrepared(
        id: HistoryFixture.preparedOne.id,
        at: HistoryFixture.preparedOne.at.add(const Duration(hours: 3)),
        templateIds: HistoryFixture.preparedOne.templateIds,
      );
      when(() => load(any())).thenAnswer((invocation) async {
        final params =
            invocation.positionalArguments.single as LoadCaseHistoryParams;

        return Result.success(
          params.cursor == null
              ? HistoryFixture.chunk(
                  HistoryFixture.firstPage,
                  nextCursor: 'page2',
                )
              : HistoryFixture.chunk([later, ...HistoryFixture.secondPage]),
        );
      });
      final bloc = build()..add(const CaseHistoryRequested());
      await pumpEventQueue();

      bloc.add(const CaseHistoryMoreRequested());
      await pumpEventQueue();

      expect(
        bloc.state.items.where((item) => item.id == later.id).single,
        same(later),
      );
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

  group('подготовленные документы (AG-0046, D80)', () {
    Future<CaseHistoryBloc> loadedWith(List<CaseHistoryItem> items) async {
      when(() => load(any()))
          .thenAnswer((_) async => Result.success(HistoryFixture.chunk(items)));
      final bloc = build()..add(const CaseHistoryRequested());
      await pumpEventQueue();

      return bloc;
    }

    test('один документ — S9 по месту, ход журнала — запасной', () async {
      final bloc = await loaded();
      final commands = record(bloc);
      final place = HistoryDocumentInStep(
        number: 2,
        title: 'Привлечь к ответственности',
        planCreatedAt: DateTime(2026, 10, 14),
        turnId: 'mock-ready-v2',
      );
      when(() => resolveDocument(any()))
          .thenAnswer((_) async => Result.success(place));

      bloc.add(const CaseHistoryDocumentTapped('ev-prepared-one'));
      await pumpEventQueue();

      final command = commands.single as CaseHistoryOpenDocumentCommand;
      expect(command.templateId, 'pet_admin_liability');
      expect(command.place, place);
      verify(
        () => resolveDocument(
          const ResolveHistoryDocumentParams(
            caseId: HistoryFixture.caseId,
            templateId: 'pet_admin_liability',
            currentTurnId: 'mock-ready-v2',
          ),
        ),
      ).called(1);
      await bloc.close();
    });

    test('один документ, use case упал — S9 «из каталога»', () async {
      final bloc = await loaded();
      final commands = record(bloc);
      when(() => resolveDocument(any()))
          .thenAnswer((_) async => const Result.failure(NoConnectionFailure()));

      bloc.add(const CaseHistoryDocumentTapped('ev-prepared-one'));
      await pumpEventQueue();

      final command = commands.single as CaseHistoryOpenDocumentCommand;
      expect(
        command.place,
        const HistoryDocumentFromCatalog(turnId: 'mock-ready-v2'),
      );
      await bloc.close();
    });

    test('набор — текущий S8 по журналу, план не читается', () async {
      final bloc = await loaded();
      final commands = record(bloc);

      bloc.add(const CaseHistoryDocumentTapped('ev-prepared-all'));
      await pumpEventQueue();

      expect(
        (commands.single as CaseHistoryOpenCurrentPlanCommand).turnId,
        'mock-ready-v2',
      );
      verifyZeroInteractions(loadCurrentPlanTurn);
      verifyZeroInteractions(resolveDocument);
      await bloc.close();
    });

    test('набор, версии плана нет в журнале — ход из getPlan', () async {
      final bloc = await loadedWith([
        HistoryFixture.preparedAll,
        HistoryFixture.created,
      ]);
      final commands = record(bloc);
      when(() => loadCurrentPlanTurn(HistoryFixture.caseId))
          .thenAnswer((_) async => const Result.success('turn-current'));

      bloc.add(const CaseHistoryDocumentTapped('ev-prepared-all'));
      await pumpEventQueue();

      expect(
        (commands.single as CaseHistoryOpenCurrentPlanCommand).turnId,
        'turn-current',
      );
      await bloc.close();
    });

    test('набор, плана нет — без реакции', () async {
      final bloc = await loadedWith([
        HistoryFixture.preparedAll,
        HistoryFixture.created,
      ]);
      final commands = record(bloc);
      when(() => loadCurrentPlanTurn(HistoryFixture.caseId))
          .thenAnswer((_) async => const Result.failure(PlanNotFoundFailure()));

      bloc.add(const CaseHistoryDocumentTapped('ev-prepared-all'));
      await pumpEventQueue();

      expect(commands, isEmpty);
      await bloc.close();
    });

    test('повторное нажатие, пока ищется место, — не уходит', () async {
      final bloc = await loaded();
      final commands = record(bloc);
      final pending = Completer<Result<AppFailure, HistoryDocumentPlace>>();
      when(() => resolveDocument(any())).thenAnswer((_) => pending.future);

      bloc
        ..add(const CaseHistoryDocumentTapped('ev-prepared-one'))
        ..add(const CaseHistoryDocumentTapped('ev-prepared-one'));
      await pumpEventQueue();
      pending.complete(const Result.success(HistoryDocumentFromCatalog()));
      await pumpEventQueue();

      expect(commands, hasLength(1));
      verify(() => resolveDocument(any())).called(1);
      await bloc.close();
    });
  });
}
