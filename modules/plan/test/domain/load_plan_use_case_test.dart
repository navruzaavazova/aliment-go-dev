import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/case_data.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:plan/domain/entities/plan_outcome.dart';
import 'package:plan/domain/entities/plan_screen_data.dart';
import 'package:plan/domain/entities/plan_target.dart';
import 'package:plan/domain/usecases/load_plan_use_case.dart';
import 'package:reference/reference.dart';

import '../support/plan_fixture.dart';

class _MockTurns extends Mock implements TurnRepository {}

class _MockCases extends Mock implements CaseRepository {}

class _MockPlans extends Mock implements PlanRepository {}

class _MockCatalog extends Mock implements CatalogRepository {}

class _MockBank extends Mock implements QuestionBankRepository {}

class _FixedClock implements AppClock {
  @override
  DateTime now() => PlanFixture.today;
}

void main() {
  late _MockTurns turns;
  late _MockCases cases;
  late _MockPlans plans;
  late _MockCatalog catalog;
  late _MockBank bank;
  late LoadPlanUseCase useCase;

  const target = PlanTarget(
    caseId: PlanFixture.caseId,
    turnId: PlanFixture.turnId,
  );

  void whenTurn(TurnResult? result, {TurnStatus status = TurnStatus.ready}) =>
      when(
        () => turns.getTurn(
          caseId: any(named: 'caseId'),
          turnId: any(named: 'turnId'),
        ),
      ).thenAnswer(
        (_) async => TurnSnapshot(
          turn: PlanFixture.turn(status: status, result: result),
          serverNow: PlanFixture.createdAt,
        ),
      );

  void whenCase() =>
      when(() => cases.getCase(caseId: any(named: 'caseId')))
          .thenAnswer((_) async => PlanFixture.caseEntity());

  setUp(() {
    turns = _MockTurns();
    cases = _MockCases();
    plans = _MockPlans();
    catalog = _MockCatalog();
    bank = _MockBank();
    when(
      bank.get,
    ).thenAnswer((_) async => QuestionBank(version: 'v1', questions: const []));
    useCase = LoadPlanUseCase(
      turnRepository: turns,
      planRepository: plans,
      caseRepository: cases,
      catalogRepository: catalog,
      bankRepository: bank,
      resolver: DeadlineResolver(WorkingDayCalendar.ru()),
      clock: _FixedClock(),
    );
    when(() => catalog.get(ensureIds: any(named: 'ensureIds')))
        .thenAnswer((_) async => PlanFixture.catalog);
    whenCase();
  });

  PlanOutcome success(Result<AppFailure, PlanOutcome> result) =>
      result.fold(onSuccess: (o) => o, onFailure: (f) => fail('$f'));

  AppFailure failure(Result<AppFailure, PlanOutcome> result) =>
      result.fold(onSuccess: (o) => fail('$o'), onFailure: (f) => f);

  test(
    'план устарел у дела — staleSince = последнее изменение (D73)',
    () async {
      whenTurn(ReadyTurnResult(PlanFixture.withDocuments()));
      final stale = PlanFixture.caseEntity(planStatus: PlanStatus.stale);
      when(() => cases.getCase(caseId: any(named: 'caseId')))
          .thenAnswer((_) async => stale);

      final outcome = success(await useCase(target));

      expect((outcome as PlanReady).data.staleSince, stale.updatedAt);
    },
  );

  test('ready — план собран, каталог — по документам плана и шагов', () async {
    whenTurn(ReadyTurnResult(PlanFixture.withDocuments()));

    final outcome = success(await useCase(target));

    expect(outcome, isA<PlanReady>());
    final data = (outcome as PlanReady).data;
    expect(data.caseTitle, PlanFixture.caseTitle);
    expect(data.allSteps, hasLength(3));
    expect(data.staleSince, isNull);
    verify(
      () => catalog.get(
        ensureIds: {...PlanFixture.baseDocuments, 'complaint_osp_head'},
      ),
    ).called(1);
  });

  test('банк не загрузился — план без спецблоков, а не ошибка (D74)', () async {
    whenTurn(ReadyTurnResult(PlanFixture.withBlocks()));
    when(bank.get).thenThrow(const NoConnectionFailure());

    final data = (success(await useCase(target)) as PlanReady).data;

    expect(data.mainSteps, hasLength(5));
    expect(data.blocks, isEmpty);
    expect(data.sections, isEmpty);
  });

  test('банк есть — шаги блоков разделами (AG-0044)', () async {
    whenTurn(ReadyTurnResult(PlanFixture.withBlocks()));
    when(bank.get).thenAnswer((_) async => PlanFixture.blockBank);

    final data = (success(await useCase(target)) as PlanReady).data;

    expect(data.sections.map((section) => section.blockId), [
      'search',
      'koap_5_35_1',
    ]);
    expect(data.sections.first.title, 'Розыск');
  });

  group('«Действий не требуется» (D74)', () {
    test('no_action без шагов — PlanNoAction с сутью модели', () async {
      whenTurn(ReadyTurnResult(PlanFixture.noAction()));

      final outcome = success(await useCase(target));

      expect(outcome, isA<PlanNoAction>());
      expect(
        (outcome as PlanNoAction).data.summary,
        PlanFixture.noAction().summary,
      );
    });

    test('no_action с шагами — обычный план: шаги не теряются', () async {
      whenTurn(
        ReadyTurnResult(PlanFixture.noAction(steps: [PlanFixture.step(n: 1)])),
      );

      final outcome = success(await useCase(target));

      expect((outcome as PlanReady).data.allSteps, hasLength(1));
    });

    test('прежняя версия no_action — тоже PlanNoAction, в архиве', () async {
      when(
        () => plans.getPlanVersion(
          caseId: any(named: 'caseId'),
          version: any(named: 'version'),
        ),
      ).thenAnswer((_) async => PlanFixture.noAction());

      final outcome = success(
        await useCase(
          const PlanTarget.version(caseId: PlanFixture.caseId, version: 5),
        ),
      );

      expect((outcome as PlanNoAction).data.isArchiveVersion, isTrue);
    });
  });

  test('каталог — и документы вариантов «или» (D74)', () async {
    whenTurn(ReadyTurnResult(PlanFixture.withStepDetails()));

    await useCase(target);

    verify(
      () => catalog.get(ensureIds: {'req_ip_status_info', 'not_in_catalog'}),
    ).called(1);
  });

  test('stop — причина, название дела, дата хода и текст ситуации', () async {
    whenTurn(const StopTurnResult(StopReason.abroad), status: TurnStatus.stop);

    final outcome = success(await useCase(target));

    expect(
      outcome,
      PlanStopped(
        reason: StopReason.abroad,
        caseTitle: PlanFixture.caseTitle,
        completedAt: DateTime.utc(2026, 9, 19, 10, 0, 9),
      ),
    );
    verifyNever(() => catalog.get(ensureIds: any(named: 'ensureIds')));
  });

  group('завершённое дело — только чтение (AG-0031)', () {
    final archivedAt = DateTime.utc(2026, 10, 12);

    void whenCaseWith(CaseStatus status, {DateTime? archivedAt}) {
      final base = PlanFixture.caseEntity();
      when(() => cases.getCase(caseId: any(named: 'caseId'))).thenAnswer(
        (_) async => Case(
          id: base.id,
          title: base.title,
          status: status,
          planStatus: base.planStatus,
          createdAt: base.createdAt,
          updatedAt: DateTime.utc(2026, 10, 20),
          facts: base.facts,
          archivedAt: archivedAt,
        ),
      );
    }

    test('ready — дата завершения из archived_at', () async {
      whenTurn(ReadyTurnResult(PlanFixture.withDocuments()));
      whenCaseWith(CaseStatus.archived, archivedAt: archivedAt);

      final data = (success(await useCase(target)) as PlanReady).data;

      expect(data.archivedAt, archivedAt);
      expect(data.isArchived, isTrue);
    });

    test('без archived_at — дата последней правки', () async {
      whenTurn(ReadyTurnResult(PlanFixture.withDocuments()));
      whenCaseWith(CaseStatus.archived);

      final data = (success(await useCase(target)) as PlanReady).data;

      expect(data.archivedAt, DateTime.utc(2026, 10, 20));
    });

    test('stop — дата завершения в итоге', () async {
      whenTurn(
        const StopTurnResult(StopReason.abroad),
        status: TurnStatus.stop,
      );
      whenCaseWith(CaseStatus.archived, archivedAt: archivedAt);

      final outcome = success(await useCase(target)) as PlanStopped;

      expect(outcome.archivedAt, archivedAt);
    });

    test('незнакомый статус — в работе, archived_at не смотрим', () async {
      whenTurn(ReadyTurnResult(PlanFixture.withDocuments()));
      whenCaseWith(CaseStatus.unknown, archivedAt: archivedAt);

      final data = (success(await useCase(target)) as PlanReady).data;

      expect(data.isArchived, isFalse);
    });
  });

  test('ход не ready и не stop — PlanNotAvailable', () async {
    for (final result in <TurnResult?>[
      null,
      const UnsupportedTurnResult(),
      const NeedInfoTurnResult(round: 1, questionIds: ['q1_1'], reason: ''),
    ]) {
      whenTurn(result);
      useCase = LoadPlanUseCase(
        turnRepository: turns,
        planRepository: plans,
        caseRepository: cases,
        catalogRepository: catalog,
        bankRepository: bank,
        resolver: DeadlineResolver(WorkingDayCalendar.ru()),
        clock: _FixedClock(),
      );

      expect(success(await useCase(target)), const PlanNotAvailable());
    }
  });

  test('404 дела важнее сетевой ошибки хода — без повтора', () async {
    when(
      () => turns.getTurn(
        caseId: any(named: 'caseId'),
        turnId: any(named: 'turnId'),
      ),
    ).thenThrow(const NoConnectionFailure());
    when(() => cases.getCase(caseId: any(named: 'caseId')))
        .thenThrow(const CaseNotFoundFailure());

    expect(failure(await useCase(target)), isA<CaseNotFoundFailure>());
  });

  test('повтор добирает только то, что не пришло', () async {
    whenTurn(ReadyTurnResult(PlanFixture.withDocuments()));
    when(() => cases.getCase(caseId: any(named: 'caseId')))
        .thenThrow(const NoConnectionFailure());

    expect(failure(await useCase(target)), isA<NoConnectionFailure>());

    whenCase();
    expect(success(await useCase(target)), isA<PlanReady>());
    verify(
      () => turns.getTurn(
        caseId: any(named: 'caseId'),
        turnId: any(named: 'turnId'),
      ),
    ).called(1);
    verify(() => cases.getCase(caseId: PlanFixture.caseId)).called(2);
  });

  test('каталог не загрузился — ошибка наверх', () async {
    whenTurn(ReadyTurnResult(PlanFixture.withDocuments()));
    when(() => catalog.get(ensureIds: any(named: 'ensureIds')))
        .thenThrow(const NoConnectionFailure());

    expect(failure(await useCase(target)), isA<NoConnectionFailure>());
  });

  group('прежняя версия — S8 в архиве (D72)', () {
    const archiveTarget = PlanTarget.version(
      caseId: PlanFixture.caseId,
      version: 1,
      currentVersion: 2,
      currentTurnId: 'turn-v2',
    );

    void whenVersion() => when(
      () => plans.getPlanVersion(
        caseId: any(named: 'caseId'),
        version: any(named: 'version'),
      ),
    ).thenAnswer((_) async => PlanFixture.withDocuments());

    test('версия плана и дело — архив без статусов и «Мои подачи»', () async {
      whenVersion();

      final outcome = success(await useCase(archiveTarget));

      final data = (outcome as PlanReady).data;
      expect(
        data.archive,
        const PlanVersionArchive(
          version: 1,
          currentVersion: 2,
          currentTurnId: 'turn-v2',
        ),
      );
      expect(data.submissionsEntry, isNull);
      expect(data.archivedAt, isNull);
      expect(
        data.allSteps
            .expand((step) => step.documents)
            .map((document) => document.status)
            .toSet(),
        {PlanDocumentStatus.archived},
      );
      verify(() => plans.getPlanVersion(caseId: PlanFixture.caseId, version: 1))
          .called(1);
      verifyNever(
        () => turns.getTurn(
          caseId: any(named: 'caseId'),
          turnId: any(named: 'turnId'),
        ),
      );
    });

    test('версии нет — PlanNotFoundFailure важнее сети дела', () async {
      when(
        () => plans.getPlanVersion(
          caseId: any(named: 'caseId'),
          version: any(named: 'version'),
        ),
      ).thenThrow(const PlanNotFoundFailure());
      when(() => cases.getCase(caseId: any(named: 'caseId')))
          .thenThrow(const NoConnectionFailure());

      expect(failure(await useCase(archiveTarget)), isA<PlanNotFoundFailure>());
    });

    test('«Повторить» добирает только недостающее', () async {
      whenVersion();
      when(() => cases.getCase(caseId: any(named: 'caseId')))
          .thenThrow(const NoConnectionFailure());
      await useCase(archiveTarget);
      whenCase();

      success(await useCase(archiveTarget));

      verify(
        () => plans.getPlanVersion(
          caseId: any(named: 'caseId'),
          version: any(named: 'version'),
        ),
      ).called(1);
    });
  });
}
