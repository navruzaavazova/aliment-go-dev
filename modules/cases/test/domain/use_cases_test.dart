import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/case_data.dart';
import 'package:cases/domain/entities/case_hub_data.dart';
import 'package:cases/domain/entities/case_state.dart';
import 'package:cases/domain/entities/cases_overview.dart';
import 'package:cases/domain/entities/complaint_target.dart';
import 'package:cases/domain/failures/case_hub_offline_failure.dart';
import 'package:cases/domain/usecases/load_case_hub_use_case.dart';
import 'package:cases/domain/usecases/load_cases_use_case.dart';
import 'package:cases/domain/usecases/rename_case_use_case.dart';
import 'package:cases/domain/usecases/resolve_complaint_use_case.dart';
import 'package:cases/domain/usecases/set_case_archived_use_case.dart';
import 'package:cases/domain/usecases/start_new_case_use_case.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:reference/reference.dart';
import 'package:tokens/tokens.dart';

import '../support/cases_fixture.dart';
import '../support/result_x.dart';

class _MockCaseRepository extends Mock implements CaseRepository {}

class _MockPlanRepository extends Mock implements PlanRepository {}

class _MockCatalogRepository extends Mock implements CatalogRepository {}

class _MockDraftService extends Mock implements LocalIntakeDraftService {}

class _MockVisitService extends Mock implements CaseVisitService {}

class _MockTokensService extends Mock implements TokensService {}

class _FixedClock implements AppClock {
  @override
  DateTime now() => DateTime(2026, 10, 20, 12);
}

void main() {
  late _MockCaseRepository caseRepository;
  late _MockPlanRepository planRepository;
  late _MockCatalogRepository catalogRepository;
  late _MockDraftService draftService;
  late _MockVisitService visitService;
  late _MockTokensService tokensService;

  setUpAll(() => registerFallbackValue(<String>{}));

  setUp(() {
    caseRepository = _MockCaseRepository();
    planRepository = _MockPlanRepository();
    catalogRepository = _MockCatalogRepository();
    draftService = _MockDraftService();
    visitService = _MockVisitService();
    tokensService = _MockTokensService();
    when(tokensService.hasLiveSession).thenAnswer((_) async => true);
    when(draftService.status).thenAnswer((_) async => null);
    when(visitService.transferred).thenAnswer((_) async => {});
    when(() => visitService.retainOnly(any())).thenAnswer((_) async {});
    when(() => catalogRepository.get(ensureIds: any(named: 'ensureIds')))
        .thenAnswer((_) async => Catalog(version: '1', items: const []));
  });

  group('LoadCasesUseCase', () {
    LoadCasesUseCase useCase() => LoadCasesUseCase(
      caseRepository: caseRepository,
      draftService: draftService,
      visitService: visitService,
      tokensService: tokensService,
      clock: _FixedClock(),
    );

    test('с сессией — список, черновик и гостевые пометки', () async {
      when(caseRepository.listCases).thenAnswer(
        (_) async => [
          summary('a', kind: NextActionKind.missingData),
          summary('b', kind: NextActionKind.missingData),
        ],
      );
      when(visitService.transferred).thenAnswer((_) async => {'b'});

      final result = await useCase().call(const EmptyUseCaseParams());

      final overview = result.successValue();
      expect(overview.cases, hasLength(2));
      expect(overview.now.top?.caseId, 'a');
      expect(
        overview.cases.where((item) => item.isTransferred).single.summary?.id,
        'b',
      );
      expect(overview.isGuest, isFalse);
    });

    test('срок жалобы истёк — по часам, а не по серверу', () async {
      when(caseRepository.listCases).thenAnswer(
        (_) async => [
          summary('a', action: appeal(dueAt: DateTime(2026, 10, 19))),
        ],
      );

      final result = await useCase().call(const EmptyUseCaseParams());

      expect(
        result.successValue().cases.single.state.appealDeadline,
        AppealDeadline.expired,
      );
    });

    test('отметки удалённых дел выкидываются по списку сервера', () async {
      when(caseRepository.listCases)
          .thenAnswer((_) async => [summary('a'), summary('b')]);

      await useCase().call(const EmptyUseCaseParams());

      verify(() => visitService.retainOnly({'a', 'b'})).called(1);
    });

    test('гость — без запроса списка, только черновик', () async {
      when(tokensService.hasLiveSession).thenAnswer((_) async => false);
      when(draftService.status)
          .thenAnswer((_) async => const LocalIntakeDraft(finished: false));

      final result = await useCase().call(const EmptyUseCaseParams());

      final overview = result.successValue();
      expect(overview.isGuest, isTrue);
      expect(overview.cases.single.isLocalDraft, isTrue);
      expect(overview.now.top, isNull);
      verifyNever(caseRepository.listCases);
      verifyNever(visitService.transferred);
      verifyNever(() => visitService.retainOnly(any()));
    });

    test('нет сети и кэша нет — ошибка наверх как есть', () async {
      when(caseRepository.listCases).thenThrow(const NoConnectionFailure());
      when(caseRepository.cachedCases).thenAnswer((_) async => null);

      final result = await useCase().call(const EmptyUseCaseParams());

      expect(result.failureValue(), isA<NoConnectionFailure>());
    });

    for (final (failure, reason) in <(AppFailure, CasesStaleReason)>[
      (const NoConnectionFailure(), CasesStaleReason.offline),
      (
        const NetworkInfraFailure(statusCode: 503),
        CasesStaleReason.serverError,
      ),
    ]) {
      test(
        '${failure.runtimeType} и есть кэш — список из кэша, $reason',
        () async {
          when(caseRepository.listCases).thenThrow(failure);
          when(caseRepository.cachedCases).thenAnswer(
            (_) async => [summary('a', kind: NextActionKind.missingData)],
          );

          final overview = (await useCase().call(const EmptyUseCaseParams()))
              .successValue();

          expect(overview.staleReason, reason);
          expect(overview.cases.single.summary?.id, 'a');
          // Кэш мог устареть — отметки по нему не чистятся.
          verifyNever(() => visitService.retainOnly(any()));
        },
      );
    }

    test('4xx кэшем не прикрывается — ошибка наверх', () async {
      when(caseRepository.listCases)
          .thenThrow(const ServerFailure<String>(model: 'x', statusCode: 409));

      final result = await useCase().call(const EmptyUseCaseParams());

      expect(result.failureValue(), isA<ServerFailure<String>>());
      verifyNever(caseRepository.cachedCases);
    });
  });

  test('StartNewCaseUseCase — исход сервиса как есть', () async {
    when(draftService.startNew).thenAnswer(
      (_) async => const StartNewFailed(StartNewFailure.noConnection),
    );

    final result = await StartNewCaseUseCase(draftService: draftService)
        .call(const EmptyUseCaseParams());

    expect(
      result.successValue(),
      const StartNewFailed(StartNewFailure.noConnection),
    );
  });

  group('LoadCaseHubUseCase', () {
    LoadCaseHubUseCase useCase() => LoadCaseHubUseCase(
      caseRepository: caseRepository,
      planRepository: planRepository,
      catalogRepository: catalogRepository,
      draftService: draftService,
      resolver: DeadlineResolver(WorkingDayCalendar.ru()),
      clock: _FixedClock(),
    );

    test('дело и план — состояние plan, каталог по документам', () async {
      when(() => caseRepository.getCase(caseId: any(named: 'caseId')))
          .thenAnswer((_) async => caseEntity());
      when(() => planRepository.getPlan(caseId: any(named: 'caseId')))
          .thenAnswer((_) async => plan(documents: ['req_a']));

      final result = await useCase().call('case-1');

      expect(result.successValue().kind, CaseHubKind.plan);
      verify(() => catalogRepository.get(ensureIds: {'req_a'})).called(1);
    });

    test('plan_not_found — черновик', () async {
      when(() => caseRepository.getCase(caseId: any(named: 'caseId')))
          .thenAnswer((_) async => caseEntity());
      when(() => planRepository.getPlan(caseId: any(named: 'caseId')))
          .thenThrow(const PlanNotFoundFailure());

      final result = await useCase().call('case-1');

      expect(result.successValue().kind, CaseHubKind.draft);
    });

    test('case_not_found — наверх', () async {
      when(() => caseRepository.getCase(caseId: any(named: 'caseId')))
          .thenThrow(const CaseNotFoundFailure());
      when(() => planRepository.getPlan(caseId: any(named: 'caseId')))
          .thenThrow(const CaseNotFoundFailure());

      final result = await useCase().call('case-1');

      expect(result.failureValue(), isA<CaseNotFoundFailure>());
    });

    test('«Повторить» добирает только недостающее, forget — всё', () async {
      when(() => caseRepository.getCase(caseId: any(named: 'caseId')))
          .thenAnswer((_) async => caseEntity());
      when(() => planRepository.getPlan(caseId: any(named: 'caseId')))
          .thenThrow(const NoConnectionFailure());
      when(() => caseRepository.cachedSummary(any()))
          .thenAnswer((_) async => null);
      final hub = useCase();

      expect(
        (await hub.call('case-1')).failureValue(),
        isA<CaseHubOfflineFailure>(),
      );

      when(() => planRepository.getPlan(caseId: any(named: 'caseId')))
          .thenAnswer((_) async => plan());
      expect((await hub.call('case-1')).successValue().kind, CaseHubKind.plan);
      verify(() => caseRepository.getCase(caseId: 'case-1')).called(1);

      hub.forget();
      await hub.call('case-1');
      verify(() => caseRepository.getCase(caseId: 'case-1')).called(1);
    });

    test('нет сети — шапка из кэша списка (Д-104)', () async {
      when(() => caseRepository.getCase(caseId: any(named: 'caseId')))
          .thenThrow(const NoConnectionFailure());
      when(() => planRepository.getPlan(caseId: any(named: 'caseId')))
          .thenThrow(const NoConnectionFailure());
      final cached = summary('case-1', kind: NextActionKind.missingData);
      when(() => caseRepository.cachedSummary('case-1'))
          .thenAnswer((_) async => cached);

      final failure = (await useCase().call('case-1')).failureValue();

      expect(
        failure,
        isA<CaseHubOfflineFailure>().having((f) => f.cached, 'cached', cached),
      );
    });
  });

  group('ResolveComplaintUseCase', () {
    ResolveComplaintUseCase useCase() =>
        ResolveComplaintUseCase(planRepository: planRepository);

    test('не в плане — каталог, без запроса плана', () async {
      final result = await useCase().call(
        const NowComplaint(
          caseId: 'case-1',
          templateId: 'complaint_osp_head',
          inPlan: false,
          turnId: 'turn-1',
        ),
      );

      expect(
        result.successValue(),
        const ComplaintTarget(
          caseId: 'case-1',
          templateId: 'complaint_osp_head',
          turnId: 'turn-1',
        ),
      );
      verifyZeroInteractions(planRepository);
    });

    test('в плане — шаг с жалобой', () async {
      when(() => planRepository.getPlan(caseId: any(named: 'caseId')))
          .thenAnswer(
            (_) async => plan(
              steps: [
                step(1, documents: ['req_a']),
                step(2, documents: ['complaint_osp_head']),
              ],
            ),
          );

      final result = await useCase().call(
        const NowComplaint(
          caseId: 'case-1',
          templateId: 'complaint_osp_head',
          inPlan: true,
        ),
      );

      final target = result.successValue();
      expect(target.step?.number, 2);
      expect(target.step?.title, 'Шаг 2');
      expect(target.turnId, 'turn-1');
    });

    test('в плане, но план не пришёл — каталог', () async {
      when(() => planRepository.getPlan(caseId: any(named: 'caseId')))
          .thenThrow(const NoConnectionFailure());

      final result = await useCase().call(
        const NowComplaint(
          caseId: 'case-1',
          templateId: 'complaint_osp_head',
          inPlan: true,
        ),
      );

      expect(result.successValue().step, isNull);
    });
  });

  group('RenameCaseUseCase (SPEC AG-0031 §2)', () {
    setUpAll(() => registerFallbackValue(const CaseRename(null)));

    Future<CasePatch> renameTo(String? title) async {
      when(
        () => caseRepository.updateCase(
          caseId: any(named: 'caseId'),
          patch: any(named: 'patch'),
        ),
      ).thenAnswer((_) async => caseEntity());

      await RenameCaseUseCase(repository: caseRepository)
          .call(RenameCaseParams(caseId: 'case-1', title: title));

      return verify(
            () => caseRepository.updateCase(
              caseId: 'case-1',
              patch: captureAny(named: 'patch'),
            ),
          ).captured.single
          as CasePatch;
    }

    test('пробелы по краям обрезаются', () async {
      expect(await renameTo('  Мой иск  '), const CaseRename('Мой иск'));
    });

    test('только пробелы — название из плана', () async {
      expect(await renameTo('   '), const CaseRename(null));
    });

    test('«Вернуть название из плана» — null', () async {
      expect(await renameTo(null), const CaseRename(null));
    });
  });

  test('SetCaseArchivedUseCase — статус в патче', () async {
    registerFallbackValue(const CaseArchive(isArchived: true));
    when(
      () => caseRepository.updateCase(
        caseId: any(named: 'caseId'),
        patch: any(named: 'patch'),
      ),
    ).thenAnswer((_) async => caseEntity());

    await SetCaseArchivedUseCase(repository: caseRepository)
        .call(const SetCaseArchivedParams(caseId: 'case-1', isArchived: false));

    verify(
      () => caseRepository.updateCase(
        caseId: 'case-1',
        patch: const CaseArchive(isArchived: false),
      ),
    ).called(1);
  });
}
