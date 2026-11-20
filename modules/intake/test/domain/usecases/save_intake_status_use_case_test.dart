import 'package:alimony_core/alimony_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intake/data/repository/intake_draft_repository_impl.dart';
import 'package:intake/domain/entities/debtor_draft.dart';
import 'package:intake/domain/entities/enforcement_draft.dart';
import 'package:intake/domain/entities/field_value.dart';
import 'package:intake/domain/entities/intake_draft.dart';
import 'package:intake/domain/entities/intake_step.dart';
import 'package:intake/domain/entities/parties_draft.dart';
import 'package:intake/domain/entities/sync_outcome.dart';
import 'package:intake/domain/entities/writ_draft.dart';
import 'package:intake/domain/services/intake_sync_service.dart';
import 'package:intake/domain/usecases/save_intake_status_use_case.dart';
import 'package:mocktail/mocktail.dart';

import '../../support/memory_storage.dart';

class _MockSyncService extends Mock implements IntakeSyncService {}

void main() {
  late IntakeDraftRepositoryImpl repository;
  late _MockSyncService syncService;
  late SaveIntakeStatusUseCase useCase;

  const active = IntakeDraft(
    completedSteps: {
      IntakeStep.status,
      IntakeStep.parties,
      IntakeStep.enforcement,
      IntakeStep.debtor,
    },
    enforcement: EnforcementDraft(
      status: EnforcementStatus.active,
      number: '12-ИП',
      debtAmount: 1000,
    ),
    debtor: DebtorDraft(wanted: YesNoUnknown.yes),
  );

  setUp(() {
    repository = IntakeDraftRepositoryImpl(
      secureStorage: MemorySecureStorage(),
      localStorage: MemoryLocalStorage(),
      uuid: SequentialUuid(),
      logger: MockLogger(),
    );
    syncService = _MockSyncService();
    when(syncService.sync).thenAnswer((_) async => const SyncDeferred());
    useCase = SaveIntakeStatusUseCase(
      draftRepository: repository,
      syncService: syncService,
    );
  });

  Future<IntakeDraft?> run(IntakeDraft draft, EnforcementStatus status) async {
    await repository.save(draft);
    final result = await useCase(
      SaveIntakeStatusParams(draft: draft, status: status),
    );

    return result.fold(onSuccess: (draft) => draft, onFailure: (_) => null);
  }

  test(
    'первый выбор: шаг пройден, указатель — на сторонах, отправка',
    () async {
      final saved = await run(const IntakeDraft(), EnforcementStatus.closed);

      expect(saved?.enforcement.status, EnforcementStatus.closed);
      expect(saved?.step, IntakeStep.parties);
      expect(saved?.completedSteps, {IntakeStep.status});
      expect(await repository.read(), saved);
      verify(syncService.sync).called(1);
    },
  );

  test('смена статуса: S4.6 стёрт и ушёл из пройденных в хранилище', () async {
    final saved = await run(active, EnforcementStatus.closed);
    final stored = await repository.read();

    expect(stored, saved);
    expect(stored?.completedSteps, {
      IntakeStep.status,
      IntakeStep.parties,
      IntakeStep.enforcement,
    });
    expect(stored?.debtor, const DebtorDraft());
    expect(stored?.enforcement.status, EnforcementStatus.closed);
    expect(stored?.enforcement.number, '12-ИП');
  });

  test('тот же статус: черновик не меняется, набор не сужается', () async {
    final saved = await run(active, EnforcementStatus.active);

    expect(saved?.debtor, active.debtor);
    expect(saved?.completedSteps, active.completedSteps);
    expect(saved?.step, IntakeStep.parties);
  });

  group('ответ о листе (D84)', () {
    Future<IntakeDraft?> answer(
      IntakeDraft draft, {
      required bool? writSent,
    }) async {
      await repository.save(draft, replaceCompletedSteps: true);
      final result = await useCase(
        SaveIntakeStatusParams(
          draft: draft,
          status: EnforcementStatus.notOpened,
          writSent: writSent,
        ),
      );

      return result.fold(onSuccess: (draft) => draft, onFailure: (_) => null);
    }

    test('«Да» с «возбуждено»: маршрут из двух шагов, указатель — на «Подаче листа», стороны вне маршрута ушли из пройденных', () async {
      final saved = await answer(active, writSent: true);
      final stored = await repository.read();

      expect(saved?.enforcement.writSent, isTrue);
      expect(saved?.route.count, 2);
      expect(saved?.step, IntakeStep.enforcement);
      expect(stored?.completedSteps, {
        IntakeStep.status,
        IntakeStep.enforcement,
      });
    });

    test('«Нет» → «Да»: набор сужается в хранилище, стороны стёрты', () async {
      const notSent = IntakeDraft(
        completedSteps: {IntakeStep.status, IntakeStep.parties},
        enforcement: EnforcementDraft(
          status: EnforcementStatus.notOpened,
          writSent: false,
        ),
      );

      final saved = await answer(notSent, writSent: true);
      final stored = await repository.read();

      expect(stored, saved);
      expect(stored?.completedSteps, {IntakeStep.status});
      expect(stored?.step, IntakeStep.enforcement);
    });

    test('анкета готового дела: «Да» → «Нет» — стороны и ИД не стёрты, ОСП и «Что известно…» — из дела (D84)', () async {
      final caseBaseline = IntakeDraft(
        parties: const PartiesDraft(
          creditorFullName: 'Иванова Мария',
          creditorPhone: '+79001234567',
        ),
        writ: const WritDraft(number: 'ФС 012345678'),
        enforcement: EnforcementDraft(
          status: EnforcementStatus.closed,
          closedAt: DateTime(2026, 5),
          region: '77',
          ospName: 'ОСП по ЦАО',
          ospHeadName: const FieldFilled('Петров П. П.'),
          knownInfo: 'Работает на стройке',
        ),
      );
      final entered = caseBaseline.copyWith(
        enforcement: caseBaseline.enforcement.withStatus(
          EnforcementStatus.notOpened,
        ),
      );
      Future<IntakeDraft?> answerCase(
        IntakeDraft draft, {
        required bool isSent,
      }) async {
        final result = await useCase(
          SaveIntakeStatusParams(
            draft: draft,
            status: EnforcementStatus.notOpened,
            writSent: isSent,
            caseBaseline: caseBaseline,
          ),
        );

        return result.fold(onSuccess: (draft) => draft, onFailure: (_) => null);
      }

      final yes = await answerCase(entered, isSent: true);
      expect(yes?.parties, caseBaseline.parties);
      expect(yes?.writ, caseBaseline.writ);
      expect(yes?.enforcement.region, isNull);

      final no = await answerCase(yes!, isSent: false);
      expect(no?.parties, caseBaseline.parties);
      expect(no?.writ, caseBaseline.writ);
      expect(no?.enforcement.region, '77');
      expect(no?.enforcement.ospName, 'ОСП по ЦАО');
      expect(no?.enforcement.ospHeadName, const FieldFilled('Петров П. П.'));
      expect(no?.enforcement.knownInfo, 'Работает на стройке');
      expect(no?.enforcement.closedAt, isNull);
      expect(no?.route.count, 4);
    });

    test('ответ при другом статусе не пишется', () async {
      await repository.save(const IntakeDraft());
      final result = await useCase(
        const SaveIntakeStatusParams(
          draft: IntakeDraft(),
          status: EnforcementStatus.closed,
          writSent: true,
        ),
      );

      expect(
        result.fold(
          onSuccess: (draft) => draft.enforcement.writSent,
          onFailure: (_) => false,
        ),
        isNull,
      );
    });
  });
}
