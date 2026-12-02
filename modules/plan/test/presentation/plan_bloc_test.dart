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
import 'package:plan/domain/usecases/check_guide_use_case.dart';
import 'package:plan/domain/usecases/download_document_use_case.dart';
import 'package:plan/domain/usecases/download_guide_use_case.dart';
import 'package:plan/domain/usecases/download_plan_documents_use_case.dart';
import 'package:plan/domain/usecases/load_plan_use_case.dart';
import 'package:plan/domain/usecases/open_guide_use_case.dart';
import 'package:plan/presentation/bloc/plan_bloc.dart';

import '../support/download_fixture.dart';
import '../support/plan_fixture.dart';
import '../support/plan_harness.dart'
    show FakeFileOpenService, FakeGuideRepository;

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
  late FakeGuideRepository guides;
  late FakeFileOpenService fileOpen;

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
    guides = FakeGuideRepository();
    fileOpen = FakeFileOpenService();
  });

  PlanBloc build() => PlanBloc(
    target: target,
    loadPlan: loadPlan,
    downloadPlanDocuments: downloadAll,
    downloadDocument: downloadOne,
    checkGuide: CheckGuideUseCase(repository: guides),
    downloadGuide: DownloadGuideUseCase(repository: guides),
    openGuide: OpenGuideUseCase(fileOpenService: fileOpen),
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

    test('смена статуса (D84) — команда с делом и статусом', () async {
      expect(
        await commandsAfter(
          PlanReady(data),
          const PlanStatusSwitchTapped(EnforcementStatus.notOpened),
        ),
        [
          isA<PlanSwitchStatusCommand>()
              .having((c) => c.caseTitle, 'caseTitle', PlanFixture.caseTitle)
              .having((c) => c.status, 'status', EnforcementStatus.notOpened),
        ],
      );
    });

    test('смена статуса в завершённом деле — ничего (D70)', () async {
      final archived = PlanGrouping.build(
        plan: PlanFixture.closedLost(),
        caseTitle: PlanFixture.caseTitle,
        facts: PlanFixture.closedFacts,
        catalog: PlanFixture.catalog,
        resolver: DeadlineResolver(WorkingDayCalendar.ru()),
        today: PlanFixture.today,
        archivedAt: DateTime(2026, 9, 30),
      );

      expect(
        await commandsAfter(
          PlanReady(archived),
          const PlanStatusSwitchTapped(EnforcementStatus.notOpened),
        ),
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
      currentTurnId: 'turn-v2',
    );
    final archiveData = PlanGrouping.build(
      plan: PlanFixture.withDocuments(),
      caseTitle: PlanFixture.caseTitle,
      facts: PlanFixture.caseEntity().facts,
      catalog: PlanFixture.catalog,
      resolver: DeadlineResolver(WorkingDayCalendar.ru()),
      today: PlanFixture.today,
      archive: const PlanVersionArchive(version: 1, currentTurnId: 'turn-v2'),
    );

    Future<List<PlanCommand>> commandsAfter(PlanEvent event) async {
      whenLoad(Result.success(PlanReady(archiveData)));
      final bloc = PlanBloc(
        target: archiveTarget,
        loadPlan: loadPlan,
        downloadPlanDocuments: downloadAll,
        downloadDocument: downloadOne,
        checkGuide: CheckGuideUseCase(repository: guides),
        downloadGuide: DownloadGuideUseCase(repository: guides),
        openGuide: OpenGuideUseCase(fileOpenService: fileOpen),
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
        checkGuide: CheckGuideUseCase(repository: guides),
        downloadGuide: DownloadGuideUseCase(repository: guides),
        openGuide: OpenGuideUseCase(fileOpenService: fileOpen),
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
    PlanScreenData blocksData({
      DateTime? archivedAt,
      EnforcementStatus status = EnforcementStatus.active,
    }) => PlanGrouping.build(
      plan: PlanFixture.withBlocks(),
      caseTitle: PlanFixture.caseTitle,
      facts: PlanFixture.factsWith(status),
      catalog: PlanFixture.catalog,
      resolver: DeadlineResolver(WorkingDayCalendar.ru()),
      today: PlanFixture.today,
      archivedAt: archivedAt,
      bank: PlanFixture.blockBank,
    );

    Future<List<PlanCommand>> commandsAfter(
      PlanEvent event, {
      DateTime? archivedAt,
      EnforcementStatus status = EnforcementStatus.active,
    }) async {
      whenLoad(
        Result.success(
          PlanReady(blocksData(archivedAt: archivedAt, status: status)),
        ),
      );
      final bloc = build();
      final commands = bloc.uiCommandsStream.toList();

      bloc.add(const PlanRequested());
      await Future<void>.delayed(Duration.zero);
      bloc.add(event);
      await Future<void>.delayed(Duration.zero);
      await bloc.close();

      return commands;
    }

    test(
      '«Добавить спецблок» — шит: не начатые, затем закрытые (D85)',
      () async {
        final commands = await commandsAfter(const PlanAddBlockTapped());
        final sheet = commands.single as PlanShowBlocksCommand;

        expect(sheet.items.map((item) => (item.blockId, item.state)), [
          ('penalty', PlanBlockState.notStarted),
          ('uk_157', PlanBlockState.closed),
        ]);
      },
    );

    test('шит: только чтение и пустой шит — ничего', () async {
      expect(
        await commandsAfter(
          const PlanAddBlockTapped(),
          archivedAt: DateTime(2026, 10),
        ),
        isEmpty,
      );
      expect(
        await commandsAfter(
          const PlanAddBlockTapped(),
          status: EnforcementStatus.notOpened,
        ),
        isEmpty,
      );
    });

    test('шит: план не загружен — ничего', () async {
      final bloc = build();
      final commands = bloc.uiCommandsStream.toList();

      bloc.add(const PlanAddBlockTapped());
      await Future<void>.delayed(Duration.zero);
      await bloc.close();

      expect(await commands, isEmpty);
    });

    blocTest<PlanBloc, PlanState>(
      '«Перейти к блоку» в плане — свёрнутый раздел раскрывается до прокрутки',
      setUp: () => whenLoad(Result.success(PlanReady(blocksData()))),
      build: build,
      act: (bloc) async {
        bloc.add(const PlanRequested());
        await Future<void>.delayed(Duration.zero);
        bloc.add(
          const PlanGoToBlockTapped(
            PlanBlockLink(blockId: 'search', title: 'Розыск', inPlan: true),
          ),
        );
      },
      skip: 2,
      expect: () => [
        isA<PlanState>().having(
          (state) => state.sectionOverrides,
          'sectionOverrides',
          {'search': true},
        ),
      ],
    );

    test('строка шита «не начат» — вопросы блока', () async {
      final commands = await commandsAfter(const PlanBlockTapped('penalty'));
      final open = commands.single as PlanOpenBlockCommand;

      expect((open.blockId, open.isRestart), ('penalty', false));
    });

    test('строка шита «закрыт» — «Пройти заново»', () async {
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
      '«Перейти к блоку» в блок «в плане» — к его разделу, без хода',
      () async {
        final commands = await commandsAfter(
          const PlanGoToBlockTapped(
            PlanBlockLink(blockId: 'search', title: 'Розыск', inPlan: true),
          ),
        );

        expect((commands.single as PlanScrollToBlockCommand).blockId, 'search');
      },
    );

    test(
      'кнопка шага-отметки — S7 блока с вопросами по кнопке (D89)',
      () async {
        final commands = await commandsAfter(
          const PlanStepAskTapped(
            PlanStepAsk(blockId: 'uk_157', questionIds: ['q16_7']),
          ),
        );
        final open = commands.single as PlanOpenBlockCommand;

        expect((open.blockId, open.isRestart), ('uk_157', false));
        expect(open.ask, ['q16_7']);
      },
    );

    test('кнопка шага-отметки в завершённом деле — ничего', () async {
      expect(
        await commandsAfter(
          const PlanStepAskTapped(
            PlanStepAsk(blockId: 'uk_157', questionIds: ['q16_7']),
          ),
          archivedAt: DateTime(2026, 10),
        ),
        isEmpty,
      );
    });

    test('только чтение, неизвестный блок и блок в плане — ничего', () async {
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
      // Блок в плане — раздел, строки шита у него нет (D85).
      expect(await commandsAfter(const PlanBlockTapped('search')), isEmpty);
    });

    group('раскрытие разделов (AG-0044)', () {
      bool expanded(PlanState state, String blockId) => state.isSectionExpanded(
        state.data!.sections.firstWhere(
          (section) => section.blockId == blockId,
        ),
      );

      test('по умолчанию — правило домена', () async {
        whenLoad(Result.success(PlanReady(blocksData())));
        final bloc = build()..add(const PlanRequested());
        await Future<void>.delayed(Duration.zero);

        // «Розыск» — шаги без документов: свёрнут.
        expect(expanded(bloc.state, 'search'), isFalse);
        await bloc.close();
      });

      test('тап по шапке — раскрыт, повторный — свёрнут', () async {
        whenLoad(Result.success(PlanReady(blocksData())));
        final bloc = build()..add(const PlanRequested());
        await Future<void>.delayed(Duration.zero);

        bloc.add(const PlanBlockSectionToggled('search'));
        await Future<void>.delayed(Duration.zero);
        expect(expanded(bloc.state, 'search'), isTrue);

        bloc.add(const PlanBlockSectionToggled('search'));
        await Future<void>.delayed(Duration.zero);
        expect(expanded(bloc.state, 'search'), isFalse);
        await bloc.close();
      });

      test('выбор держится после тихой перезагрузки (D61)', () async {
        whenLoad(Result.success(PlanReady(blocksData())));
        final bloc = build()..add(const PlanRequested());
        await Future<void>.delayed(Duration.zero);
        bloc.add(const PlanBlockSectionToggled('search'));
        await Future<void>.delayed(Duration.zero);

        bloc.add(const PlanRefreshRequested());
        await Future<void>.delayed(Duration.zero);

        expect(bloc.state.sectionOverrides, {'search': true});
        expect(expanded(bloc.state, 'search'), isTrue);
        await bloc.close();
      });

      test(
        'выбор держится во время и после скачивания (withDownload)',
        () async {
          const one = PlanDownloadDocument('req_ip_status_info');
          when(() => downloadOne(any())).thenAnswer(
            (_) async => const Result.success(DocumentDownloadOutcome.saved),
          );
          whenLoad(
            Result.success(
              PlanReady(
                PlanGrouping.build(
                  plan: PlanFixture.withSections(),
                  caseTitle: PlanFixture.caseTitle,
                  facts: PlanFixture.factsWithDelivery(),
                  catalog: PlanFixture.catalog,
                  resolver: DeadlineResolver(WorkingDayCalendar.ru()),
                  today: PlanFixture.today,
                  bank: PlanFixture.blockBank,
                ),
              ),
            ),
          );
          final bloc = build()..add(const PlanRequested());
          await Future<void>.delayed(Duration.zero);
          // «5.35.1 КоАП» — только ожидание, по умолчанию свёрнут.
          expect(expanded(bloc.state, 'koap_5_35_1'), isFalse);
          bloc.add(const PlanBlockSectionToggled('koap_5_35_1'));
          await Future<void>.delayed(Duration.zero);
          final states = <PlanState>[];
          final sub = bloc.stream.listen(states.add);

          bloc.add(const PlanDownloadRequested(one));
          await Future<void>.delayed(Duration.zero);
          await bloc.close();
          await sub.cancel();

          expect(states.map((s) => s.download), [one, null]);
          expect(
            states.map((s) => s.sectionOverrides),
            everyElement({'koap_5_35_1': true}),
          );
          expect(expanded(states.last, 'koap_5_35_1'), isTrue);
        },
      );

      test('блока нет среди разделов — ничего', () async {
        whenLoad(Result.success(PlanReady(blocksData())));
        final bloc = build()..add(const PlanRequested());
        await Future<void>.delayed(Duration.zero);

        bloc.add(const PlanBlockSectionToggled('ghost'));
        await Future<void>.delayed(Duration.zero);

        expect(bloc.state.sectionOverrides, isEmpty);
        await bloc.close();
      });
    });
  });
  group('ход блока по ответу после возврата (AG-0039)', () {
    final answeredAt = DateTime(2026, 9, 24);

    Submission sent(
      String templateId, {
      SubmissionResponse response = SubmissionResponse.refusal,
      DateTime? responseAt,
    }) => Submission(
      id: 'sub-$templateId',
      templateId: templateId,
      submittedAt: DateTime(2026, 9, 21),
      channel: SubmissionChannel.post,
      response: response,
      responseAt: response == SubmissionResponse.none
          ? null
          : responseAt ?? answeredAt,
    );

    PlanScreenData grouped(
      List<Submission> submissions, {
      Plan? plan,
      DateTime? archivedAt,
    }) => PlanGrouping.build(
      plan: plan ?? PlanFixture.withBlockReply(),
      caseTitle: PlanFixture.caseTitle,
      facts: Facts(submissions: submissions),
      catalog: PlanFixture.catalog,
      resolver: DeadlineResolver(WorkingDayCalendar.ru()),
      today: PlanFixture.today,
      archivedAt: archivedAt,
      bank: PlanFixture.blockBank,
    );

    /// Показан [before], затем перечитывания по очереди отвечают [after].
    Future<List<PlanUpdateBlockCommand>> commandsAfter(
      PlanScreenData before,
      List<Result<AppFailure, PlanOutcome>> after,
    ) async {
      whenLoad(Result.success(PlanReady(before)));
      final bloc = build();
      final commands = <PlanCommand>[];
      final subscription = bloc.uiCommandsStream.listen(commands.add);

      bloc.add(const PlanRequested());
      await Future<void>.delayed(Duration.zero);
      for (final result in after) {
        whenLoad(result);
        bloc.add(const PlanRefreshRequested());
        await Future<void>.delayed(Duration.zero);
      }
      await subscription.cancel();
      await bloc.close();

      return commands.whereType<PlanUpdateBlockCommand>().toList();
    }

    Result<AppFailure, PlanOutcome> ready(PlanScreenData data) =>
        Result.success(PlanReady(data));

    test('ответ появился — ход блока с отпечатком ответа', () async {
      final commands = await commandsAfter(grouped([]), [
        ready(grouped([sent('req_ip_status_info')])),
      ]);

      expect(commands, hasLength(1));
      expect(commands.single.blockId, 'koap_5_35_1');
      expect(
        commands.single.replyKey,
        'req_ip_status_info:refusal:${answeredAt.toUtc().toIso8601String()}:',
      );
    });

    test('ответ исправлен (вид или дата) — снова ход', () async {
      final before = grouped([sent('req_ip_status_info')]);

      expect(
        await commandsAfter(before, [
          ready(
            grouped([
              sent(
                'req_ip_status_info',
                response: SubmissionResponse.formalReply,
              ),
            ]),
          ),
        ]),
        hasLength(1),
      );
      expect(
        await commandsAfter(before, [
          ready(
            grouped([
              sent('req_ip_status_info', responseAt: DateTime(2026, 9, 25)),
            ]),
          ),
        ]),
        hasLength(1),
      );
    });

    test(
      'ничего не изменилось, ответ стёрт, подача удалена — хода нет',
      () async {
        final before = grouped([sent('req_ip_status_info')]);

        expect(await commandsAfter(before, [ready(before)]), isEmpty);
        expect(
          await commandsAfter(before, [
            ready(
              grouped([
                sent('req_ip_status_info', response: SubmissionResponse.none),
              ]),
            ),
          ]),
          isEmpty,
        );
        expect(await commandsAfter(before, [ready(grouped([]))]), isEmpty);
      },
    );

    test('дело в архиве — хода нет', () async {
      final archivedAt = DateTime(2026, 9, 25);

      expect(
        await commandsAfter(grouped([], archivedAt: archivedAt), [
          ready(grouped([sent('req_ip_status_info')], archivedAt: archivedAt)),
        ]),
        isEmpty,
      );
    });

    test('шаг без блока — хода нет', () async {
      final plan = PlanFixture.withDocuments();

      expect(
        await commandsAfter(grouped([], plan: plan), [
          ready(grouped([sent('req_ip_status_info')], plan: plan)),
        ]),
        isEmpty,
      );
    });

    test('ответы в двух блоках — ход по первому в порядке шагов', () async {
      final plan = PlanFixture.withDocuments(
        steps: [
          PlanFixture.step(
            n: 1,
            kind: StepKind.document,
            documents: const ['req_ip_status_info'],
            blockId: 'search',
          ),
          PlanFixture.step(
            n: 2,
            kind: StepKind.document,
            documents: const ['complaint_osp_head'],
            blockId: 'koap_5_35_1',
          ),
        ],
      );

      final both = [sent('complaint_osp_head'), sent('req_ip_status_info')];
      final commands = await commandsAfter(grouped([], plan: plan), [
        ready(grouped(both, plan: plan)),
      ]);

      expect(commands.map((command) => command.blockId), ['search']);
    });

    test('не перечиталось — ход на следующем удачном перечитывании', () async {
      final commands = await commandsAfter(grouped([]), [
        const Result.failure(NoConnectionFailure()),
        ready(grouped([sent('req_ip_status_info')])),
      ]);

      expect(commands.map((command) => command.blockId), ['koap_5_35_1']);
    });

    test('возвраты подряд — оба перечитаны, ответ не теряется', () async {
      whenLoad(Result.success(PlanReady(grouped([]))));
      final bloc = build();
      final commands = <PlanCommand>[];
      final subscription = bloc.uiCommandsStream.listen(commands.add);
      bloc.add(const PlanRequested());
      await Future<void>.delayed(Duration.zero);

      final answered = Completer<Result<AppFailure, PlanOutcome>>();
      var calls = 0;
      when(() => loadPlan(any())).thenAnswer(
        (_) =>
            calls++ == 0 ? Future.value(ready(grouped([]))) : answered.future,
      );
      bloc
        ..add(const PlanRefreshRequested())
        ..add(const PlanRefreshRequested());
      await Future<void>.delayed(Duration.zero);
      answered.complete(ready(grouped([sent('req_ip_status_info')])));
      await Future<void>.delayed(Duration.zero);
      await subscription.cancel();
      await bloc.close();

      expect(calls, 2);
      expect(commands.whereType<PlanUpdateBlockCommand>(), hasLength(1));
    });
  });
}
