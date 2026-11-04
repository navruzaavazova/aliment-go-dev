import 'dart:async';

import 'package:alimony_core/alimony_core.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:case_data/case_data.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:plan/domain/entities/download_all_outcome.dart';
import 'package:plan/domain/entities/plan_block_item.dart';
import 'package:plan/domain/entities/plan_outcome.dart';
import 'package:plan/domain/entities/plan_screen_data.dart';
import 'package:plan/domain/entities/plan_target.dart';
import 'package:plan/domain/plan_grouping.dart';
import 'package:plan/domain/usecases/download_document_use_case.dart';
import 'package:plan/domain/usecases/download_plan_documents_use_case.dart';
import 'package:plan/domain/usecases/load_plan_use_case.dart';
import 'package:plan/presentation/bloc/plan_bloc.dart';

import '../support/download_fixture.dart';
import '../support/plan_fixture.dart';

class _MockLoadPlan extends Mock implements LoadPlanUseCase {}

class _MockDownloadAll extends Mock implements DownloadPlanDocumentsUseCase {}

class _MockDownloadOne extends Mock implements DownloadDocumentUseCase {}

class _FakeDownloadAllParams extends Fake
    implements DownloadPlanDocumentsParams {}

class _FakeDownloadOneParams extends Fake implements DownloadDocumentParams {}

class _MockLogger extends Mock implements Logger {}

void main() {
  late _MockLoadPlan loadPlan;
  late _MockDownloadAll downloadAll;
  late _MockDownloadOne downloadOne;
  late _MockLogger logger;

  const target = PlanTarget(
    caseId: PlanFixture.caseId,
    turnId: PlanFixture.turnId,
  );
  final data = PlanGrouping.build(
    plan: PlanFixture.withDocuments(),
    caseTitle: PlanFixture.caseTitle,
    facts: PlanFixture.caseEntity().facts,
    catalog: PlanFixture.catalog,
    resolver: DeadlineResolver(WorkingDayCalendar.ru()),
    today: PlanFixture.today,
  );
  const stop = PlanStopped(
    reason: StopReason.abroad,
    caseTitle: PlanFixture.caseTitle,
  );

  setUpAll(() {
    registerFallbackValue(target);
    registerFallbackValue(_FakeDownloadAllParams());
    registerFallbackValue(_FakeDownloadOneParams());
  });

  setUp(() {
    loadPlan = _MockLoadPlan();
    downloadAll = _MockDownloadAll();
    downloadOne = _MockDownloadOne();
    logger = _MockLogger();
  });

  PlanBloc build() => PlanBloc(
    target: target,
    loadPlan: loadPlan,
    downloadPlanDocuments: downloadAll,
    downloadDocument: downloadOne,
    logger: logger,
  );

  void whenLoad(Result<AppFailure, PlanOutcome> result) =>
      when(() => loadPlan(any())).thenAnswer((_) async => result);

  blocTest<PlanBloc, PlanState>(
    'ready — план',
    setUp: () => whenLoad(Result.success(PlanReady(data))),
    build: build,
    act: (bloc) => bloc.add(const PlanRequested()),
    expect: () => [
      const PlanState(target: target),
      PlanState(target: target, phase: PlanScreenPhase.plan, data: data),
    ],
  );

  blocTest<PlanBloc, PlanState>(
    'stop — S8-stop',
    setUp: () => whenLoad(const Result.success(stop)),
    build: build,
    act: (bloc) => bloc.add(const PlanRequested()),
    // Первое — загрузка.
    skip: 1,
    expect: () => [
      const PlanState(target: target, phase: PlanScreenPhase.stop, stop: stop),
    ],
  );

  blocTest<PlanBloc, PlanState>(
    'no_action — «Действий не требуется» (D74)',
    setUp: () => whenLoad(Result.success(PlanNoAction(data))),
    build: build,
    act: (bloc) => bloc.add(const PlanRequested()),
    // Первое — загрузка.
    skip: 1,
    expect: () => [
      PlanState(target: target, phase: PlanScreenPhase.noAction, data: data),
    ],
  );

  test('ход без плана и стопа — к делу', () async {
    whenLoad(const Result.success(PlanNotAvailable()));
    final bloc = build();
    final commands = bloc.uiCommandsStream.toList();

    bloc.add(const PlanRequested());
    await Future<void>.delayed(Duration.zero);
    await bloc.close();

    expect(await commands, [isA<PlanOpenCaseCommand>()]);
  });

  blocTest<PlanBloc, PlanState>(
    'нет сети — ошибка с повтором',
    setUp: () => whenLoad(const Result.failure(NoConnectionFailure())),
    build: build,
    act: (bloc) => bloc.add(const PlanRequested()),
    // Первое — загрузка.
    skip: 1,
    expect: () => [
      const PlanState(target: target, phase: PlanScreenPhase.error),
    ],
  );

  for (final failure in <AppFailure>[
    const TurnNotFoundFailure(),
    const CaseNotFoundFailure(),
  ]) {
    blocTest<PlanBloc, PlanState>(
      '${failure.runtimeType} — ошибка без повтора',
      setUp: () => whenLoad(Result.failure(failure)),
      build: build,
      act: (bloc) => bloc.add(const PlanRequested()),
      skip: 1,
      expect: () => [
        const PlanState(
          target: target,
          phase: PlanScreenPhase.error,
          canRetry: false,
        ),
      ],
    );
  }

  for (final failure in <AppFailure>[
    const UnauthorizedFailure(statusCode: 401),
    const RequestCancelledFailure(),
  ]) {
    blocTest<PlanBloc, PlanState>(
      '${failure.runtimeType} — экран остаётся на скелете, ничего нового',
      setUp: () => whenLoad(Result.failure(failure)),
      build: build,
      act: (bloc) => bloc.add(const PlanRequested()),
      expect: () => [const PlanState(target: target)],
    );
  }

  group('S5 по делу (D58, D72)', () {
    const assumption = 'Исходим из того, что должник не работает официально.';

    Future<List<PlanCommand>> commandsAfter(
      PlanOutcome? outcome,
      PlanEvent event,
    ) async {
      if (outcome != null) whenLoad(Result.success(outcome));
      final bloc = build();
      final commands = bloc.uiCommandsStream.toList();

      if (outcome != null) bloc.add(const PlanRequested());
      await Future<void>.delayed(Duration.zero);
      bloc.add(event);
      await Future<void>.delayed(Duration.zero);
      await bloc.close();

      return commands;
    }

    Matcher edit({String? disputed}) => isA<PlanEditSituationCommand>()
        .having((c) => c.caseTitle, 'caseTitle', PlanFixture.caseTitle)
        .having((c) => c.disputedAssumption, 'disputedAssumption', disputed);

    test('«Ситуация изменилась» — дело из плана', () async {
      expect(
        await commandsAfter(
          PlanReady(data),
          const PlanSituationChangedTapped(),
        ),
        [edit()],
      );
    });

    test('«Ситуация изменилась» из «Действий не требуется» (D74)', () async {
      expect(
        await commandsAfter(
          PlanNoAction(data),
          const PlanSituationChangedTapped(),
        ),
        [edit()],
      );
    });

    test('«Это не так» — ещё и допущение', () async {
      expect(
        await commandsAfter(
          PlanReady(data),
          const PlanAssumptionWrongTapped(assumption),
        ),
        [edit(disputed: assumption)],
      );
    });

    test('«Изменить ответ» — дело из стопа', () async {
      expect(await commandsAfter(stop, const PlanEditAnswerTapped()), [edit()]);
    });

    test('ни плана, ни стопа — ничего', () async {
      expect(
        await commandsAfter(null, const PlanSituationChangedTapped()),
        isEmpty,
      );
    });
  });

  group('тихая перезагрузка после S9 (D61)', () {
    final refreshed = PlanGrouping.build(
      plan: PlanFixture.withDocuments(),
      caseTitle: 'Иванов И. И. (после S9)',
      facts: PlanFixture.caseEntity().facts,
      catalog: PlanFixture.catalog,
      resolver: DeadlineResolver(WorkingDayCalendar.ru()),
      today: PlanFixture.today,
    );

    blocTest<PlanBloc, PlanState>(
      'успех — новый план без скелета, ход и дело перечитаны',
      setUp: () => whenLoad(Result.success(PlanReady(data))),
      build: build,
      act: (bloc) async {
        bloc.add(const PlanRequested());
        await Future<void>.delayed(Duration.zero);
        whenLoad(Result.success(PlanReady(refreshed)));
        bloc.add(const PlanRefreshRequested());
      },
      skip: 2,
      expect: () => [
        PlanState(target: target, phase: PlanScreenPhase.plan, data: refreshed),
      ],
      verify: (_) => verify(() => loadPlan.forget()).called(1),
    );

    blocTest<PlanBloc, PlanState>(
      'ошибка — показанный план остаётся',
      setUp: () => whenLoad(Result.success(PlanReady(data))),
      build: build,
      act: (bloc) async {
        bloc.add(const PlanRequested());
        await Future<void>.delayed(Duration.zero);
        whenLoad(const Result.failure(NoConnectionFailure()));
        bloc.add(const PlanRefreshRequested());
      },
      skip: 2,
      expect: () => <PlanState>[],
    );

    blocTest<PlanBloc, PlanState>(
      'не план на экране — не перечитываем',
      build: build,
      act: (bloc) => bloc.add(const PlanRefreshRequested()),
      expect: () => <PlanState>[],
      verify: (_) => verifyNever(() => loadPlan(any())),
    );
  });

  test('документ — с шагом, где он стоит первым', () async {
    whenLoad(Result.success(PlanReady(data)));
    final bloc = build();
    final commands = bloc.uiCommandsStream.toList();

    bloc.add(const PlanRequested());
    await Future<void>.delayed(Duration.zero);
    bloc
      ..add(const PlanDocumentTapped('req_ip_status_info'))
      ..add(const PlanDocumentTapped('complaint_osp_head'))
      ..add(const PlanDocumentTapped('not_in_steps'));
    await Future<void>.delayed(Duration.zero);
    await bloc.close();

    Matcher open(String id, int? number, String? title) =>
        isA<PlanOpenDocumentCommand>()
            .having((c) => c.templateId, 'templateId', id)
            .having((c) => c.stepNumber, 'stepNumber', number)
            .having((c) => c.stepTitle, 'stepTitle', title);

    expect(await commands, [
      open('req_ip_status_info', 1, 'Подайте базовые ходатайства — все сразу'),
      open('complaint_osp_head', 3, 'жалоба начальнику ОСП'),
      open('not_in_steps', null, null),
    ]);
  });

  test('документ, юрист, назад — команды роутеру', () async {
    final bloc = build();
    final commands = bloc.uiCommandsStream.toList();

    bloc
      ..add(const PlanDocumentTapped('req_ip_status_info'))
      ..add(const PlanFindLawyerTapped())
      ..add(const PlanBackTapped());
    await Future<void>.delayed(Duration.zero);
    await bloc.close();

    expect(await commands, [
      isA<PlanOpenDocumentCommand>().having(
        (command) => command.templateId,
        'templateId',
        'req_ip_status_info',
      ),
      isA<PlanFindLawyerCommand>(),
      isA<PlanOpenCaseCommand>(),
    ]);
  });

  group('скачивание (AG-0017)', () {
    const archiveName = 'Документы по алиментам 19.09.2026.zip';
    const all = PlanDownloadAll(archiveName: archiveName);
    final a = DownloadFixture.doc('a', title: 'Жалоба');
    final b = DownloadFixture.doc('b', title: 'Иск');
    final complete = DownloadFixture.data([
      DownloadFixture.steps([
        [a, b],
      ]),
    ]);

    /// Блок с загруженным планом и собранными командами.
    Future<(PlanBloc, Future<List<PlanCommand>>)> loaded(
      PlanScreenData plan,
    ) async {
      whenLoad(Result.success(PlanReady(plan)));
      final bloc = build();
      final commands = bloc.uiCommandsStream.toList();
      bloc.add(const PlanRequested());
      await Future<void>.delayed(Duration.zero);

      return (bloc, commands);
    }

    Future<List<PlanCommand>> finish(
      PlanBloc bloc,
      Future<List<PlanCommand>> commands,
    ) async {
      await Future<void>.delayed(Duration.zero);
      await bloc.close();

      return commands;
    }

    void whenAll(DownloadAllOutcome outcome) =>
        when(() => downloadAll(any()))
            .thenAnswer((_) async => Result.success(outcome));

    void whenOne(Result<AppFailure, DocumentDownloadOutcome> result) =>
        when(() => downloadOne(any())).thenAnswer((_) async => result);

    test('полный комплект — архив готовых в порядке плана, тост', () async {
      whenAll(const DownloadAllDone(2));
      final (bloc, commands) = await loaded(complete);
      final states = <PlanState>[];
      final sub = bloc.stream.listen(states.add);

      bloc.add(const PlanDownloadAllTapped(archiveName: archiveName));
      final result = await finish(bloc, commands);
      await sub.cancel();

      expect(states.map((s) => s.download), [all, null]);
      expect(result.single, isA<PlanDownloadDoneToast>());
      final params =
          verify(() => downloadAll(captureAny())).captured.single
              as DownloadPlanDocumentsParams;
      expect(params.caseId, PlanFixture.caseId);
      expect(params.documents, [a, b]);
      expect(params.archiveName, archiveName);
    });

    test(
      'есть «нужны данные» — sheet «Готово N из M», без скачивания',
      () async {
        final (bloc, commands) = await loaded(data);

        bloc.add(const PlanDownloadAllTapped(archiveName: archiveName));
        final sheet =
            (await finish(bloc, commands)).single
                as PlanShowIncompleteSheetCommand;

        expect(sheet.ready, 2);
        expect(sheet.missing.map((d) => d.templateId), [
          'pet_arrest_accounts_property',
        ]);
        expect(sheet.archiveName, archiveName);
        verifyNever(() => downloadAll(any()));
      },
    );

    test('«Дозаполнить» — S9 первого документа с «нужны данные»', () async {
      final (bloc, commands) = await loaded(data);

      bloc.add(const PlanFillMissingTapped());
      final command =
          (await finish(bloc, commands)).single as PlanOpenDocumentCommand;

      expect(command.templateId, 'pet_arrest_accounts_property');
    });

    test('готовых нет — «Скачать все» ничего не делает', () async {
      final (bloc, commands) = await loaded(
        DownloadFixture.data([
          DownloadFixture.steps([
            [DownloadFixture.doc('x', status: PlanDocumentStatus.missing)],
          ]),
        ]),
      );

      bloc.add(const PlanDownloadAllTapped(archiveName: archiveName));

      expect(await finish(bloc, commands), isEmpty);
    });

    test('часть не собралась — тост с первым упавшим', () async {
      whenAll(DownloadAllPartial(saved: 1, attempted: 2, firstFailed: b));
      final (bloc, commands) = await loaded(complete);

      bloc.add(const PlanDownloadRequested(all));
      final toast =
          (await finish(bloc, commands)).single as PlanDownloadPartialToast;

      expect((toast.saved, toast.attempted, toast.failed), (1, 2, b));
    });

    test('не собралось ничего — тост с «Повторить» того же архива', () async {
      whenAll(const DownloadAllFailed());
      final (bloc, commands) = await loaded(complete);

      bloc.add(const PlanDownloadRequested(all));
      final toast =
          (await finish(bloc, commands)).single as PlanDownloadFailedToast;

      expect(toast.archiveName, archiveName);
    });

    test('«Сохранить» закрыт — без тоста, скачивание снято', () async {
      whenAll(const DownloadAllCancelled());
      final (bloc, commands) = await loaded(complete);

      bloc.add(const PlanDownloadRequested(all));
      await Future<void>.delayed(Duration.zero);

      expect(bloc.state.download, isNull);
      expect(await finish(bloc, commands), isEmpty);
    });

    test('повторное нажатие во время скачивания — отброшено', () async {
      final pending = Completer<Result<AppFailure, DownloadAllOutcome>>();
      when(() => downloadAll(any())).thenAnswer((_) => pending.future);
      whenOne(const Result.success(DocumentDownloadOutcome.saved));
      final (bloc, commands) = await loaded(complete);

      bloc
        ..add(const PlanDownloadRequested(all))
        ..add(const PlanDownloadRequested(all))
        ..add(const PlanDownloadRequested(PlanDownloadDocument('a')))
        ..add(const PlanDownloadAllTapped(archiveName: archiveName));
      await Future<void>.delayed(Duration.zero);
      pending.complete(const Result.success(DownloadAllDone(2)));

      expect(await finish(bloc, commands), [isA<PlanDownloadDoneToast>()]);
      verify(() => downloadAll(any())).called(1);
      verifyNever(() => downloadOne(any()));
    });

    test('ушли с экрана во время сборки — ни тоста, ни состояния', () async {
      final pending = Completer<Result<AppFailure, DownloadAllOutcome>>();
      when(() => downloadAll(any())).thenAnswer((_) => pending.future);
      final (bloc, commands) = await loaded(complete);

      bloc.add(const PlanDownloadRequested(all));
      await Future<void>.delayed(Duration.zero);
      final closing = bloc.close();
      final params =
          verify(() => downloadAll(captureAny())).captured.single
              as DownloadPlanDocumentsParams;
      pending.complete(const Result.success(DownloadAllDone(2)));
      await closing;

      expect(params.isCancelled(), isTrue);
      expect(await commands, isEmpty);
    });

    group('один документ', () {
      const one = PlanDownloadDocument('a');

      test('сохранён — спиннер в строке, затем тост', () async {
        whenOne(const Result.success(DocumentDownloadOutcome.saved));
        final (bloc, commands) = await loaded(complete);
        final states = <PlanState>[];
        final sub = bloc.stream.listen(states.add);

        bloc.add(const PlanDownloadRequested(one));
        final result = await finish(bloc, commands);
        await sub.cancel();

        expect(states.map((s) => s.download), [one, null]);
        expect(result.single, isA<PlanDocumentDownloadedToast>());
        final params =
            verify(() => downloadOne(captureAny())).captured.single
                as DownloadDocumentParams;
        expect((params.caseId, params.templateId), (PlanFixture.caseId, 'a'));
      });

      test('missing_fields — тост с «Открыть» этого документа', () async {
        whenOne(const Result.success(DocumentDownloadOutcome.missingFields));
        final (bloc, commands) = await loaded(complete);

        bloc.add(const PlanDownloadRequested(one));
        final toast =
            (await finish(bloc, commands)).single
                as PlanDocumentMissingFieldsToast;

        expect(toast.templateId, 'a');
      });

      test('нет сети — тост «Не удалось скачать» с повтором', () async {
        whenOne(const Result.failure(NoConnectionFailure()));
        final (bloc, commands) = await loaded(complete);

        bloc.add(const PlanDownloadRequested(one));
        final toast =
            (await finish(bloc, commands)).single
                as PlanDocumentDownloadFailedToast;

        expect(toast.templateId, 'a');
      });

      test('401 — без тоста: разбирает сессия', () async {
        whenOne(const Result.failure(UnauthorizedFailure(statusCode: 401)));
        final (bloc, commands) = await loaded(complete);

        bloc.add(const PlanDownloadRequested(one));

        expect(await finish(bloc, commands), isEmpty);
      });

      test('«Сохранить» закрыт — без тоста', () async {
        whenOne(const Result.success(DocumentDownloadOutcome.cancelled));
        final (bloc, commands) = await loaded(complete);

        bloc.add(const PlanDownloadRequested(one));

        expect(await finish(bloc, commands), isEmpty);
      });
    });
  });

  group('S8 в архиве (D72)', () {
    const archiveTarget = PlanTarget.version(
      caseId: PlanFixture.caseId,
      version: 1,
      currentVersion: 2,
      currentTurnId: 'turn-v2',
    );
    final archiveData = PlanGrouping.build(
      plan: PlanFixture.withDocuments(),
      caseTitle: PlanFixture.caseTitle,
      facts: PlanFixture.caseEntity().facts,
      catalog: PlanFixture.catalog,
      resolver: DeadlineResolver(WorkingDayCalendar.ru()),
      today: PlanFixture.today,
      archive: const PlanVersionArchive(
        version: 1,
        currentVersion: 2,
        currentTurnId: 'turn-v2',
      ),
    );

    Future<List<PlanCommand>> commandsAfter(PlanEvent event) async {
      whenLoad(Result.success(PlanReady(archiveData)));
      final bloc = PlanBloc(
        target: archiveTarget,
        loadPlan: loadPlan,
        downloadPlanDocuments: downloadAll,
        downloadDocument: downloadOne,
        logger: logger,
      );
      final commands = bloc.uiCommandsStream.toList();
      bloc.add(const PlanRequested());
      await Future<void>.delayed(Duration.zero);
      bloc.add(event);
      await Future<void>.delayed(Duration.zero);
      await bloc.close();

      return commands;
    }

    test('«Назад» — на S10, а не к делу', () async {
      expect(await commandsAfter(const PlanBackTapped()), [
        isA<PlanCloseCommand>(),
      ]);
    });

    test('«К текущему плану» — S8 по ходу текущей версии', () async {
      final commands = await commandsAfter(const PlanToCurrentTapped());

      expect((commands.single as PlanOpenCurrentCommand).turnId, 'turn-v2');
    });

    blocTest<PlanBloc, PlanState>(
      'версии нет — ошибка без «Повторить»',
      setUp: () => whenLoad(const Result.failure(PlanNotFoundFailure())),
      build: () => PlanBloc(
        target: archiveTarget,
        loadPlan: loadPlan,
        downloadPlanDocuments: downloadAll,
        downloadDocument: downloadOne,
        logger: logger,
      ),
      act: (bloc) => bloc.add(const PlanRequested()),
      skip: 1,
      expect: () => [
        const PlanState(
          target: archiveTarget,
          phase: PlanScreenPhase.error,
          canRetry: false,
        ),
      ],
    );
  });

  group('спецблоки (D74)', () {
    PlanScreenData blocksData({DateTime? archivedAt}) => PlanGrouping.build(
      plan: PlanFixture.withBlocks(),
      caseTitle: PlanFixture.caseTitle,
      facts: PlanFixture.factsWith(EnforcementStatus.active),
      catalog: PlanFixture.catalog,
      resolver: DeadlineResolver(WorkingDayCalendar.ru()),
      today: PlanFixture.today,
      archivedAt: archivedAt,
      bank: PlanFixture.blockBank,
    );

    Future<List<PlanCommand>> commandsAfter(
      PlanEvent event, {
      DateTime? archivedAt,
    }) async {
      whenLoad(Result.success(PlanReady(blocksData(archivedAt: archivedAt))));
      final bloc = build();
      final commands = bloc.uiCommandsStream.toList();

      bloc.add(const PlanRequested());
      await Future<void>.delayed(Duration.zero);
      bloc.add(event);
      await Future<void>.delayed(Duration.zero);
      await bloc.close();

      return commands;
    }

    test('«в плане» — прокрутка к первому шагу блока', () async {
      final commands = await commandsAfter(const PlanBlockTapped('search'));

      expect((commands.single as PlanScrollToStepCommand).stepNumber, 2);
    });

    test('«не начат» — вопросы блока', () async {
      final commands = await commandsAfter(const PlanBlockTapped('penalty'));
      final open = commands.single as PlanOpenBlockCommand;

      expect((open.blockId, open.isRestart), ('penalty', false));
    });

    test('«закрыт» — «Пройти заново»', () async {
      final commands = await commandsAfter(const PlanBlockTapped('uk_157'));
      final open = commands.single as PlanOpenBlockCommand;

      expect((open.blockId, open.isRestart), ('uk_157', true));
    });

    test('«Перейти к блоку» закрытого — как «Пройти заново»', () async {
      final commands = await commandsAfter(
        const PlanGoToBlockTapped(
          PlanBlockLink(blockId: 'uk_157', title: '157 УК', isClosed: true),
        ),
      );
      final open = commands.single as PlanOpenBlockCommand;

      expect((open.blockId, open.isRestart), ('uk_157', true));
    });

    test(
      '«Перейти к блоку» в блок «в плане» — к его шагам, без хода',
      () async {
        final commands = await commandsAfter(
          const PlanGoToBlockTapped(
            PlanBlockLink(blockId: 'search', title: 'Розыск', firstStep: 2),
          ),
        );

        expect((commands.single as PlanScrollToStepCommand).stepNumber, 2);
      },
    );

    test('только чтение и неизвестный блок — ничего', () async {
      expect(
        await commandsAfter(
          const PlanGoToBlockTapped(
            PlanBlockLink(blockId: 'uk_157', title: '157 УК'),
          ),
          archivedAt: DateTime(2026, 10),
        ),
        isEmpty,
      );
      expect(await commandsAfter(const PlanBlockTapped('ghost')), isEmpty);
    });
  });
}
