import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/data/data_source/plan_remote_data_source.dart';
import 'package:case_data/data/repository/plan_repository_impl.dart';
import 'package:case_data/domain/failures/case_not_found_failure.dart';
import 'package:case_data/domain/failures/plan_not_found_failure.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:network/network.dart';

class _MockRemoteDataSource extends Mock implements PlanRemoteDataSource {}

void main() {
  late _MockRemoteDataSource remote;
  late PlanRepositoryImpl repository;

  const caseId = 'case-1';

  final plan = Plan.fromJson(const {
    'id': 'plan-1',
    'case_id': caseId,
    'turn_id': 'turn-1',
    'version': 2,
    'stale': true,
    'created_at': '2026-10-01T10:00:00Z',
    'missing_fields': {
      'req_ip_status_info': ['enforcement.ip_number'],
    },
    'algorithm': 'base',
    'summary': 'Пристав бездействует.',
    'assumptions': <String>[],
    'warnings': <Object>[],
    'steps': <Object>[],
    'documents': <Object>[],
  });

  setUp(() {
    remote = _MockRemoteDataSource();
    repository = PlanRepositoryImpl(remoteDataSource: remote);
  });

  void stubFailure(AppFailure failure) =>
      when(() => remote.getPlan(caseId: any(named: 'caseId')))
          .thenThrow(failure);

  test('200 — план как пришёл', () async {
    when(() => remote.getPlan(caseId: any(named: 'caseId')))
        .thenAnswer((_) async => plan);

    final result = await repository.getPlan(caseId: caseId);

    expect(result.turnId, 'turn-1');
    expect(result.version, 2);
    expect(result.stale, isTrue);
    expect(result.missingFields, {
      'req_ip_status_info': ['enforcement.ip_number'],
    });
    verify(() => remote.getPlan(caseId: caseId)).called(1);
  });

  test('404 plan_not_found — PlanNotFoundFailure', () async {
    stubFailure(
      const ServerFailure<ServerError>(
        statusCode: 404,
        model: ServerError(code: 'plan_not_found', message: 'No plan'),
      ),
    );

    await expectLater(
      repository.getPlan(caseId: caseId),
      throwsA(isA<PlanNotFoundFailure>()),
    );
  });

  test('404 case_not_found — CaseNotFoundFailure', () async {
    stubFailure(
      const ServerFailure<ServerError>(
        statusCode: 404,
        model: ServerError(code: 'case_not_found', message: 'Case not found'),
      ),
    );

    await expectLater(
      repository.getPlan(caseId: caseId),
      throwsA(isA<CaseNotFoundFailure>()),
    );
  });

  test('404 без кода — как без дела', () async {
    stubFailure(
      const ServerFailure<ServerError>(
        statusCode: 404,
        model: ServerError(message: 'Not Found'),
      ),
    );

    await expectLater(
      repository.getPlan(caseId: caseId),
      throwsA(isA<CaseNotFoundFailure>()),
    );
  });

  test('прочие ошибки — как пришли', () async {
    stubFailure(const NoConnectionFailure());

    await expectLater(
      repository.getPlan(caseId: caseId),
      throwsA(isA<NoConnectionFailure>()),
    );
  });

  test('5xx — как пришёл', () async {
    const failure = ServerFailure<ServerError>(
      statusCode: 500,
      model: ServerError(message: 'boom'),
    );
    stubFailure(failure);

    await expectLater(repository.getPlan(caseId: caseId), throwsA(failure));
  });

  group('версия плана — S8 в архиве (D72)', () {
    void stubVersionFailure(AppFailure failure) => when(
      () => remote.getPlanVersion(
        caseId: any(named: 'caseId'),
        version: any(named: 'version'),
      ),
    ).thenThrow(failure);

    test('200 — версия как пришла', () async {
      when(
        () => remote.getPlanVersion(
          caseId: any(named: 'caseId'),
          version: any(named: 'version'),
        ),
      ).thenAnswer((_) async => plan);

      final result = await repository.getPlanVersion(
        caseId: caseId,
        version: 2,
      );

      expect(result.version, 2);
      verify(() => remote.getPlanVersion(caseId: caseId, version: 2)).called(1);
    });

    test('404 plan_not_found — PlanNotFoundFailure', () async {
      stubVersionFailure(
        const ServerFailure<ServerError>(
          statusCode: 404,
          model: ServerError(code: 'plan_not_found', message: 'No plan'),
        ),
      );

      await expectLater(
        repository.getPlanVersion(caseId: caseId, version: 9),
        throwsA(isA<PlanNotFoundFailure>()),
      );
    });

    test('404 case_not_found — CaseNotFoundFailure', () async {
      stubVersionFailure(
        const ServerFailure<ServerError>(
          statusCode: 404,
          model: ServerError(code: 'case_not_found', message: 'Case not found'),
        ),
      );

      await expectLater(
        repository.getPlanVersion(caseId: caseId, version: 1),
        throwsA(isA<CaseNotFoundFailure>()),
      );
    });
  });
}
