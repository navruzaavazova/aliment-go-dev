import 'package:case_data/case_data.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:reference/reference.dart';
import 'package:submissions/domain/entities/my_submissions_data.dart';
import 'package:submissions/domain/entities/submissions_target.dart';
import 'package:submissions/domain/usecases/load_my_submissions_use_case.dart';

import '../support/submissions_fixture.dart';

class _MockCases extends Mock implements CaseRepository {}

class _MockTurns extends Mock implements TurnRepository {}

class _MockCatalog extends Mock implements CatalogRepository {}

void main() {
  late _MockCases cases;
  late _MockTurns turns;
  late _MockCatalog catalog;
  late LoadMySubmissionsUseCase useCase;

  const target = SubmissionsTarget(
    caseId: SubmissionsFixture.caseId,
    caseTitle: SubmissionsFixture.caseTitle,
    turnId: SubmissionsFixture.turnId,
  );

  setUp(() {
    cases = _MockCases();
    turns = _MockTurns();
    catalog = _MockCatalog();
    useCase = LoadMySubmissionsUseCase(
      caseRepository: cases,
      turnRepository: turns,
      catalogRepository: catalog,
    );
    when(() => catalog.get(ensureIds: any(named: 'ensureIds')))
        .thenAnswer((_) async => SubmissionsFixture.catalog);
  });

  Future<MySubmissionsData> load({Case? caseEntity}) async {
    final result = await useCase(
      LoadMySubmissionsParams(target, caseEntity: caseEntity),
    );

    return result.fold(onSuccess: (data) => data, onFailure: (f) => fail('$f'));
  }

  void stubCase() =>
      when(() => cases.getCase(caseId: any(named: 'caseId')))
          .thenAnswer((_) async => SubmissionsFixture.caseEntity());

  void stubTurn() =>
      when(
        () => turns.getTurn(
          caseId: any(named: 'caseId'),
          turnId: any(named: 'turnId'),
        ),
      ).thenAnswer(
        (_) async => TurnSnapshot(
          turn: SubmissionsFixture.turn(),
          serverNow: DateTime.utc(2026, 10, 9),
        ),
      );

  test(
    'дело и ход — выход «в плане» со шагом; каталог — подачи и выходы',
    () async {
      stubCase();
      stubTurn();

      final data = await load();

      expect(data.itemOf(SubmissionsFixture.id(3))?.exitStep?.number, 3);
      final ids =
          verify(() => catalog.get(ensureIds: captureAny(named: 'ensureIds')))
                  .captured
                  .single
              as Set<String>;
      expect(ids, contains('req_ip_status_info'));
      expect(ids, contains(SubmissionsFixture.complaint));
      expect(ids, contains('complaint_koap_refusal_ruling'));
    },
  );

  test('ход не загрузился — список есть, выходы «из каталога»', () async {
    stubCase();
    when(
      () => turns.getTurn(
        caseId: any(named: 'caseId'),
        turnId: any(named: 'turnId'),
      ),
    ).thenThrow(const NoConnectionFailure());

    final data = await load();

    expect(data.itemOf(SubmissionsFixture.id(3))?.exitStep, isNull);
  });

  test('без turnId — ход не запрашивается', () async {
    stubCase();

    await useCase(
      const LoadMySubmissionsParams(
        SubmissionsTarget(
          caseId: SubmissionsFixture.caseId,
          caseTitle: SubmissionsFixture.caseTitle,
        ),
      ),
    );

    verifyNever(
      () => turns.getTurn(
        caseId: any(named: 'caseId'),
        turnId: any(named: 'turnId'),
      ),
    );
  });

  test('404 дела — CaseNotFoundFailure', () async {
    when(() => cases.getCase(caseId: any(named: 'caseId')))
        .thenThrow(const CaseNotFoundFailure());
    stubTurn();

    final result = await useCase(const LoadMySubmissionsParams(target));

    expect(
      result.fold(onSuccess: (data) => data, onFailure: (f) => f),
      isA<CaseNotFoundFailure>(),
    );
  });

  test('дело и ход запоминаются; дело из формы — без getCase', () async {
    stubCase();
    stubTurn();

    await load();
    final data = await load(
      caseEntity: SubmissionsFixture.caseEntity([SubmissionsFixture.sent]),
    );

    verify(() => cases.getCase(caseId: any(named: 'caseId'))).called(1);
    verify(
      () => turns.getTurn(
        caseId: any(named: 'caseId'),
        turnId: any(named: 'turnId'),
      ),
    ).called(1);
    expect(data.all, hasLength(1));
  });

  test('forgetCase — следующий вызов перечитывает дело', () async {
    stubCase();
    stubTurn();

    await useCase(const LoadMySubmissionsParams(target));
    useCase.forgetCase();
    await useCase(const LoadMySubmissionsParams(target));

    verify(() => cases.getCase(caseId: any(named: 'caseId'))).called(2);
  });
}
