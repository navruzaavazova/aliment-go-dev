import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/case_data.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:history/domain/entities/history_document_place.dart';
import 'package:history/domain/usecases/load_current_plan_turn_use_case.dart';
import 'package:history/domain/usecases/resolve_history_document_use_case.dart';
import 'package:mocktail/mocktail.dart';

class _MockPlanRepository extends Mock implements PlanRepository {}

void main() {
  const caseId = 'case-1';
  final createdAt = DateTime.utc(2026, 10, 14, 10);
  const deadline = Deadline(
    kind: DeadlineKind.workingDays,
    value: 10,
    from: DeadlineFrom.delivery,
  );

  final plan = Plan(
    id: 'plan-2',
    caseId: caseId,
    turnId: 'turn-2',
    version: 2,
    createdAt: createdAt,
    algorithm: PlanAlgorithm.base,
    summary: '…',
    steps: const [
      PlanStep(
        n: 1,
        kind: StepKind.document,
        phase: PlanPhase.now,
        title: 'Арест счетов',
        body: '…',
        documents: ['pet_arrest_accounts_property'],
      ),
      PlanStep(
        n: 2,
        kind: StepKind.document,
        phase: PlanPhase.now,
        title: 'Жалоба',
        body: '…',
        documents: ['complaint_osp_head', 'pet_arrest_accounts_property'],
        deadline: deadline,
      ),
    ],
    documents: const [
      PlanDocument(templateId: 'pet_arrest_accounts_property', required: true),
      PlanDocument(templateId: 'complaint_osp_head', required: true),
      PlanDocument(templateId: 'req_ip_status_info', required: false),
    ],
  );

  late _MockPlanRepository repository;
  late ResolveHistoryDocumentUseCase useCase;

  setUp(() {
    repository = _MockPlanRepository();
    useCase = ResolveHistoryDocumentUseCase(planRepository: repository);
  });

  Future<HistoryDocumentPlace> resolve(
    String templateId, {
    String? currentTurnId,
  }) async => (await useCase(
    ResolveHistoryDocumentParams(
      caseId: caseId,
      templateId: templateId,
      currentTurnId: currentTurnId,
    ),
  )).fold(onSuccess: (place) => place, onFailure: (f) => fail('$f'));

  group('ResolveHistoryDocumentUseCase', () {
    setUp(
      () =>
          when(() => repository.getPlan(caseId: caseId))
              .thenAnswer((_) async => plan),
    );

    test(
      'первый шаг с документом — номер, название, срок, день плана',
      () async {
        expect(
          await resolve('complaint_osp_head'),
          HistoryDocumentInStep(
            number: 2,
            title: 'Жалоба',
            deadline: deadline,
            planCreatedAt: createdAt,
            turnId: 'turn-2',
          ),
        );
        expect(
          (await resolve(
            'pet_arrest_accounts_property',
          ) as HistoryDocumentInStep).number,
          1,
        );
      },
    );

    test('документ плана без шага — S9 «в плане» без шага', () async {
      expect(
        await resolve('req_ip_status_info'),
        HistoryDocumentInPlan(planCreatedAt: createdAt, turnId: 'turn-2'),
      );
    });

    test('нет в плане — «из каталога» с ходом плана', () async {
      expect(
        await resolve('claim_admin_calc', currentTurnId: 'turn-old'),
        const HistoryDocumentFromCatalog(turnId: 'turn-2'),
      );
    });
  });

  group('ResolveHistoryDocumentUseCase — план не прочитан', () {
    for (final (String name, AppFailure failure) in <(String, AppFailure)>[
      ('плана нет', const PlanNotFoundFailure()),
      ('дела нет', const CaseNotFoundFailure()),
      ('нет сети', const NoConnectionFailure()),
      ('5xx', const ServerFailure<Object>(statusCode: 500, model: 'boom')),
    ]) {
      test('$name — «из каталога» с ходом из журнала', () async {
        when(() => repository.getPlan(caseId: caseId)).thenThrow(failure);

        expect(
          await resolve('complaint_osp_head', currentTurnId: 'turn-journal'),
          const HistoryDocumentFromCatalog(turnId: 'turn-journal'),
        );
      });
    }
  });

  group('LoadCurrentPlanTurnUseCase', () {
    test('ход текущего плана', () async {
      when(() => repository.getPlan(caseId: caseId))
          .thenAnswer((_) async => plan);

      expect(
        await LoadCurrentPlanTurnUseCase(planRepository: repository)(caseId),
        const Result<AppFailure, String>.success('turn-2'),
      );
    });

    test('плана нет — AppFailure', () async {
      when(() => repository.getPlan(caseId: caseId))
          .thenThrow(const PlanNotFoundFailure());

      expect(
        await LoadCurrentPlanTurnUseCase(planRepository: repository)(caseId),
        const Result<AppFailure, String>.failure(PlanNotFoundFailure()),
      );
    });
  });
}
