import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/case_data.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intake/data/repository/in_memory_intake_draft_repository.dart';
import 'package:intake/data/repository/intake_case_edit_repository_impl.dart';
import 'package:intake/domain/entities/debtor_draft.dart';
import 'package:intake/domain/entities/enforcement_draft.dart';
import 'package:intake/domain/entities/intake_draft.dart';
import 'package:intake/domain/entities/intake_step.dart';
import 'package:intake/domain/usecases/load_case_edit_draft_use_case.dart';
import 'package:intake/domain/usecases/submit_case_edit_use_case.dart';
import 'package:mocktail/mocktail.dart';

class _MockCaseRepository extends Mock implements CaseRepository {}

void main() {
  late _MockCaseRepository caseRepository;
  late InMemoryIntakeDraftRepository draftRepository;
  late IntakeCaseEditRepositoryImpl editRepository;

  final caseEntity = Case(
    id: 'case-1',
    title: 'Дело о взыскании алиментов',
    status: CaseStatus.active,
    planStatus: PlanStatus.actual,
    createdAt: DateTime(2026, 9),
    updatedAt: DateTime(2026, 11),
    facts: Facts(
      enforcement: Enforcement(
        status: EnforcementStatus.closed,
        closedAt: DateTime(2026, 5),
        closedReason: ClosedReason.impossible,
        writLost: WritLost.bailiffs,
        region: '77',
      ),
      debtorProfile: const DebtorProfile(wanted: YesNoUnknown.no),
    ),
  );

  setUpAll(() => registerFallbackValue(const FactsPatch({})));

  setUp(() {
    caseRepository = _MockCaseRepository();
    draftRepository = InMemoryIntakeDraftRepository();
    editRepository = IntakeCaseEditRepositoryImpl(
      caseRepository: caseRepository,
    );
  });

  group('LoadCaseEditDraftUseCase (D84)', () {
    test('дело → черновик на шаге статуса: «не возбуждено», поля окончания стёрты, ответа о листе нет, пройденных шагов нет', () async {
      when(() => caseRepository.getCase(caseId: 'case-1'))
          .thenAnswer((_) async => caseEntity);
      final useCase = LoadCaseEditDraftUseCase(
        editRepository: editRepository,
        draftRepository: draftRepository,
      );

      final result = await useCase(
        const LoadCaseEditDraftParams(
          caseId: 'case-1',
          status: EnforcementStatus.notOpened,
        ),
      );
      final loaded = result.fold(
        onSuccess: (loaded) => loaded,
        onFailure: (failure) => throw failure,
      );
      final draft = loaded.draft;

      expect(draft.step, IntakeStep.status);
      expect(draft.completedSteps, isEmpty);
      expect(draft.enforcement.status, EnforcementStatus.notOpened);
      expect(draft.enforcement.writSent, isNull);
      expect(draft.enforcement.closedAt, isNull);
      expect(draft.enforcement.closedReason, isNull);
      expect(draft.enforcement.writLost, isNull);
      expect(draft.enforcement.region, '77');
      // S4.6 не трогается — его нет в маршруте, патч его не шлёт.
      expect(draft.debtor, const DebtorDraft(wanted: YesNoUnknown.no));
      expect(await draftRepository.read(), draft);
      // Дело как пришло — для разницы в патче правки.
      expect(loaded.baseline.enforcement.status, EnforcementStatus.closed);
      expect(loaded.baseline.enforcement.writLost, WritLost.bailiffs);
    });

    test('ошибка дела — наружу как есть', () async {
      when(() => caseRepository.getCase(caseId: 'case-1'))
          .thenThrow(const CaseNotFoundFailure());
      final useCase = LoadCaseEditDraftUseCase(
        editRepository: editRepository,
        draftRepository: draftRepository,
      );

      final result = await useCase(
        const LoadCaseEditDraftParams(
          caseId: 'case-1',
          status: EnforcementStatus.notOpened,
        ),
      );

      expect(
        result.fold(onSuccess: (_) => null, onFailure: (failure) => failure),
        isA<CaseNotFoundFailure>(),
      );
      expect(await draftRepository.read(), isNull);
    });
  });

  group('SubmitCaseEditUseCase (D84)', () {
    test(
      'один патч — разница с делом: статус, ответ о листе, без долга',
      () async {
        when(
          () => caseRepository.patchFacts(
            caseId: any(named: 'caseId'),
            patch: any(named: 'patch'),
          ),
        ).thenAnswer((_) async => caseEntity);
        final useCase = SubmitCaseEditUseCase(editRepository: editRepository);

        await useCase(
          const SubmitCaseEditParams(
            caseId: 'case-1',
            baseline: IntakeDraft(
              enforcement: EnforcementDraft(
                status: EnforcementStatus.closed,
                region: '77',
                debtAmount: 90000,
              ),
            ),
            draft: IntakeDraft(
              enforcement: EnforcementDraft(
                status: EnforcementStatus.notOpened,
                writSent: false,
                region: '77',
                debtAmount: 90000,
              ),
            ),
          ),
        );

        final patch =
            verify(
                  () => caseRepository.patchFacts(
                    caseId: 'case-1',
                    patch: captureAny(named: 'patch'),
                  ),
                ).captured.single
                as FactsPatch;
        final enforcement = patch.value['enforcement']! as Map<String, Object?>;
        expect(enforcement['status'], 'not_opened');
        expect(enforcement['writ_sent'], isFalse);
        expect(patch.value.containsKey('debt'), isFalse);
      },
    );

    test('409 case_archived — наружу, черновик не трогается', () async {
      when(
        () => caseRepository.patchFacts(
          caseId: any(named: 'caseId'),
          patch: any(named: 'patch'),
        ),
      ).thenThrow(const CaseArchivedFailure());
      final useCase = SubmitCaseEditUseCase(editRepository: editRepository);

      final result = await useCase(
        const SubmitCaseEditParams(
          caseId: 'case-1',
          baseline: IntakeDraft(),
          draft: IntakeDraft(),
        ),
      );

      expect(
        result.fold(onSuccess: (_) => null, onFailure: (failure) => failure),
        isA<CaseArchivedFailure>(),
      );
    });
  });
}
